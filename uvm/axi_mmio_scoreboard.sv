class axi_mmio_scoreboard extends uvm_component;
  `uvm_component_utils(axi_mmio_scoreboard)

  virtual dut_if vif;

  // Modelo de referência dos registradores do periférico AXI-Lite
  bit [31:0] ref_regs [bit [31:0]];
  int unsigned write_tx_count = 0;
  int unsigned read_tx_count  = 0;
  int unsigned axi_errors     = 0;

  bit [31:0] last_awaddr;
  bit [31:0] last_wdata;
  bit [31:0] last_araddr;
  bit        aw_captured = 0;
  bit        w_captured  = 0;
  bit        ar_captured = 0;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual dut_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "axi_mmio_scoreboard nao recebeu vif.")
  endfunction

  task run_phase(uvm_phase phase);
    @(negedge vif.rst);
    forever begin
      @(posedge vif.clk);
      if (vif.rst) begin
        aw_captured = 0;
        w_captured  = 0;
        ar_captured = 0;
        ref_regs.delete();
      end
      else begin
        // 1. Captura handshake de endereço de escrita (AW)
        if (vif.axi_awvalid && vif.axi_awready) begin
          last_awaddr = vif.axi_awaddr;
          aw_captured = 1;
        end

        // 2. Captura handshake de dado de escrita (W)
        if (vif.axi_wvalid && vif.axi_wready) begin
          last_wdata = vif.axi_wdata;
          w_captured = 1;
        end

        // 3. Confirma resposta de escrita (B) e atualiza modelo de referência
        if (vif.axi_bvalid && vif.axi_bready) begin
          if (aw_captured && w_captured) begin
            ref_regs[last_awaddr] = last_wdata;
            write_tx_count++;
            `uvm_info("AXI_WRITE",
              $sformatf("Write OK -> Addr=0x%08h  Data=0x%08h  BRESP=%0b",
                        last_awaddr, last_wdata, vif.axi_bresp), UVM_LOW)
            if (vif.axi_bresp !== 2'b00) begin
              axi_errors++;
              `uvm_error("AXI_BRESP_ERR", $sformatf("BRESP invalido: %0b", vif.axi_bresp))
            end
          end
          aw_captured = 0;
          w_captured  = 0;
        end

        // 4. Captura handshake de endereço de leitura (AR)
        if (vif.axi_arvalid && vif.axi_arready) begin
          last_araddr = vif.axi_araddr;
          ar_captured = 1;
        end

        // 5. Confirma dado de leitura (R) e compara com o esperado
        if (vif.axi_rvalid && vif.axi_rready && ar_captured) begin
          read_tx_count++;
          if (last_araddr == 32'h8000_000C) begin
            // Registrador 0x0C é o Timer hardware (auto-incrementa quando CTRL[0]==1)
            `uvm_info("AXI_READ_TIMER",
              $sformatf("Read Timer (0x%08h) -> Valor lido=0x%08h",
                        last_araddr, vif.axi_rdata), UVM_LOW)
            if (vif.axi_rdata == 32'h0) begin
              axi_errors++;
              `uvm_error("AXI_TIMER_ERR", "Timer foi habilitado mas retornou 0!")
            end
          end
          else if (ref_regs.exists(last_araddr)) begin
            if (vif.axi_rdata !== ref_regs[last_araddr]) begin
              axi_errors++;
              `uvm_error("AXI_DATA_MISMATCH",
                $sformatf("Addr=0x%08h: esperado=0x%08h observado=0x%08h",
                          last_araddr, ref_regs[last_araddr], vif.axi_rdata))
            end
            else begin
              `uvm_info("AXI_READ_OK",
                $sformatf("Read OK -> Addr=0x%08h  Data=0x%08h (Bateu com o escrito!)",
                          last_araddr, vif.axi_rdata), UVM_LOW)
            end
          end
          ar_captured = 0;
        end
      end
    end
  endtask

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("AXI_SUMMARY", "========== RESUMO VERIFICACAO AXI-LITE MMIO ==========", UVM_LOW)
    `uvm_info("AXI_SUMMARY",
      $sformatf("Transacoes Write=%0d | Transacoes Read=%0d | Erros AXI=%0d",
                write_tx_count, read_tx_count, axi_errors), UVM_LOW)

    if (write_tx_count > 0 && read_tx_count > 0 && axi_errors == 0)
      `uvm_info("AXI_SUMMARY", "RESULTADO AXI-LITE: PASS (100% CONFORME PROTOCOLO)", UVM_LOW)
    else
      `uvm_error("AXI_SUMMARY", "RESULTADO AXI-LITE: FAIL")
  endfunction
endclass

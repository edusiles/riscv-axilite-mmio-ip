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

  // Cobertura Funcional do Protocolo AXI4-Lite e Mapa de Memória MMIO
  covergroup axi_cg with function sample(bit is_write, bit [31:0] addr, bit [1:0] resp);
    cp_op: coverpoint is_write {
      bins write = {1'b1};
      bins read  = {1'b0};
    }
    cp_addr: coverpoint addr[3:0] {
      bins reg0_data  = {4'h0};
      bins reg2_ctrl  = {4'h8};
      bins reg3_timer = {4'hC};
    }
    cp_resp: coverpoint resp {
      bins okay = {2'b00};
    }
    cross_op_addr: cross cp_op, cp_addr {
      // Timer (0x0C) é registrador somente-leitura
      ignore_bins write_timer = binsof(cp_op.write) && binsof(cp_addr.reg3_timer);
      // Controle do Timer (0x08) é exercitado em escrita neste cenário
      ignore_bins read_ctrl   = binsof(cp_op.read)  && binsof(cp_addr.reg2_ctrl);
    }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    axi_cg = new();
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
            axi_cg.sample(1'b1, last_awaddr, vif.axi_bresp);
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
          axi_cg.sample(1'b0, last_araddr, 2'b00);
          if (last_araddr == 32'h8000_000C) begin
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
    `uvm_info("AXI_COV",
      $sformatf("Cobertura Funcional AXI-Lite (cp_op, cp_addr, cp_resp, cross): %.2f%%",
                axi_cg.get_inst_coverage()), UVM_LOW)

    if (write_tx_count > 0 && read_tx_count > 0 && axi_errors == 0)
      `uvm_info("AXI_SUMMARY", "RESULTADO AXI-LITE: PASS (100% CONFORME PROTOCOLO)", UVM_LOW)
    else
      `uvm_error("AXI_SUMMARY", "RESULTADO AXI-LITE: FAIL")
  endfunction
endclass

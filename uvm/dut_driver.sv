class dut_driver extends uvm_driver #(dut_txn);
  `uvm_component_utils(dut_driver)

  // Interface compartilhada (recebida via agent)
  virtual dut_if vif;

  realtime CLK_LOAD_HALF_PERIOD = 2ns;
  realtime WE_SETTLE_TIME       = 10ns;

  bit rst_released = 1'b0;

  uvm_analysis_port#(dut_txn) expected_port;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    expected_port = new("expected_port", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual dut_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "Virtual interface nao encontrada para o driver")
  endfunction

  // run_phase: recebe, aplica e publica transacoes
  task run_phase(uvm_phase phase);
    dut_txn tx;

    vif.we         = 1'b1;
    vif.rst        = 1'b1;
    vif.ADDR_INST  = '0;
    vif.Instrucoes = '0;
    vif.clk_load   = 1'b0;

    forever begin
      seq_item_port.get_next_item(tx);

      case (tx.kind)
        dut_txn::LOAD_INSTR: drive_load(tx);
        dut_txn::RUN_CYCLE : drive_run(tx);
      endcase

      expected_port.write(tx);

      seq_item_port.item_done();
    end
  endtask

  task drive_load(dut_txn tx);
    vif.we         = 1'b1;
    vif.rst        = 1'b1;   // mantem o pipeline em reset durante toda a carga
    rst_released   = 1'b0;   // exige nova transicao segura na proxima fase de execucao

    vif.ADDR_INST  = tx.addr_inst;
    vif.Instrucoes = tx.instr;

    `uvm_info("LOAD_INSTR",
      $sformatf("addr=0x%08h  instr=0x%08h", tx.addr_inst, tx.instr), UVM_MEDIUM)

    #(CLK_LOAD_HALF_PERIOD);
    vif.clk_load = 1'b1;     // borda de subida -> escreve a instrucao na RAM de programa
    #(CLK_LOAD_HALF_PERIOD);
    vif.clk_load = 1'b0;
    #(CLK_LOAD_HALF_PERIOD);
  endtask

  task drive_run(dut_txn tx);
    if (!rst_released) begin
      vif.we = 1'b0;
      #(WE_SETTLE_TIME);
      vif.rst = 1'b0;
      rst_released = 1'b1;
    end

    @(posedge vif.clk);
  endtask
endclass

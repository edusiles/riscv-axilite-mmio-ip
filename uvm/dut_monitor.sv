class dut_monitor extends uvm_component;
  `uvm_component_utils(dut_monitor)

  // Interface virtual
  virtual dut_if vif;

  uvm_analysis_port#(dut_txn) analysis_port;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    analysis_port = new("analysis_port", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual dut_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "Monitor nao recebeu a interface virtual")
  endfunction

  task run_phase(uvm_phase phase);
    dut_txn t;

    forever begin
      @(negedge vif.clk);
      #1;

      if (!vif.rst) begin
        t = dut_txn::type_id::create("t");
        t.kind        = dut_txn::RUN_CYCLE;
        t.dado        = vif.Dado;
        t.x_regs      = vif.x_regs;
        t.f_regs      = vif.f_regs;
        t.instr_probe = vif.ifid_instr_probe;

        analysis_port.write(t);

        `uvm_info(get_type_name(),
          $sformatf("Ciclo observado: Dado=0x%08h", t.dado), UVM_MEDIUM)
      end
    end
  endtask
endclass

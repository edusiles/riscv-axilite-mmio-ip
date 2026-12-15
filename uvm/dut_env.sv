class dut_env extends uvm_env;
  `uvm_component_utils(dut_env)

  dut_agent           agent;
  dut_scoreboard      sb;
  axi_mmio_scoreboard axi_sb;
  dut_cov             cov;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    bit enable_cov = 1;
    super.build_phase(phase);

    agent  = dut_agent::type_id::create("agent", this);
    sb     = dut_scoreboard::type_id::create("sb", this);
    axi_sb = axi_mmio_scoreboard::type_id::create("axi_sb", this);

    void'(uvm_config_db#(bit)::get(this, "", "enable_cov", enable_cov));

    if (enable_cov) begin
      cov = dut_cov::type_id::create("cov", this);
      `uvm_info("ENV", "Coverage collector habilitado", UVM_LOW)
    end
    else begin
      `uvm_info("ENV", "Coverage collector desabilitado", UVM_LOW)
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    agent.expected_port.connect(sb.expected_export);
    agent.observed_port.connect(sb.actual_export);

    if (cov != null)
      agent.observed_port.connect(cov.analysis_export);
  endfunction
endclass

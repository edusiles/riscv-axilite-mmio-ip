class dut_env extends uvm_env;
  `uvm_component_utils(dut_env)

  dut_agent           agent;
  dut_scoreboard      sb;
  axi_mmio_scoreboard axi_sb;
  dut_cov             cov;
  bit                 enable_legacy_sb = 1;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    bit enable_cov = 1;
    super.build_phase(phase);

    void'(uvm_config_db#(bit)::get(this, "", "enable_legacy_sb", enable_legacy_sb));
    void'(uvm_config_db#(bit)::get(this, "", "enable_cov", enable_cov));

    agent  = dut_agent::type_id::create("agent", this);
    axi_sb = axi_mmio_scoreboard::type_id::create("axi_sb", this);

    if (enable_legacy_sb) begin
      sb = dut_scoreboard::type_id::create("sb", this);
      `uvm_info("ENV", "Scoreboard legado (FPU/Base) habilitado", UVM_LOW)
    end
    else begin
      `uvm_info("ENV", "Scoreboard legado desabilitado (modo IP AXI-Lite MMIO)", UVM_LOW)
    end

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

    if (sb != null) begin
      agent.expected_port.connect(sb.expected_export);
      agent.observed_port.connect(sb.actual_export);
    end

    if (cov != null)
      agent.observed_port.connect(cov.analysis_export);
  endfunction
endclass

class dut_agent extends uvm_agent;
  `uvm_component_utils(dut_agent)

  // Subcomponentes
  dut_sequencer sqr;
  dut_driver    driver;
  dut_monitor   monitor;
  dut_predictor predictor;

  // Interface compartilhada
  virtual dut_if vif;

  // Ports para o scoreboard (conectados no dut_env)
  uvm_analysis_port#(dut_txn) expected_port;
  uvm_analysis_port#(dut_txn) observed_port;

  // --------------------------------------------------
  // Construtor
  // --------------------------------------------------
  function new(string name, uvm_component parent);
    super.new(name, parent);
    expected_port = new("expected_port", this);
    observed_port = new("observed_port", this);
  endfunction

  // --------------------------------------------------
  // build_phase
  // --------------------------------------------------
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);

    sqr       = dut_sequencer ::type_id::create("sqr", this);
    driver    = dut_driver    ::type_id::create("driver", this);
    monitor   = dut_monitor   ::type_id::create("monitor", this);
    predictor = dut_predictor ::type_id::create("predictor", this);

    // Interface compartilhada
    if (!uvm_config_db#(virtual dut_if)::get(this, "", "vif", vif))
      `uvm_fatal("NOVIF", "Virtual interface nao encontrada")

    // Injeta a mesma interface nos subcomponentes
    uvm_config_db#(virtual dut_if)::set(this, "driver",  "vif", vif);
    uvm_config_db#(virtual dut_if)::set(this, "monitor", "vif", vif);
  endfunction

  // --------------------------------------------------
  // connect_phase
  // --------------------------------------------------
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);

    // Sequencer -> Driver
    driver.seq_item_port.connect(sqr.seq_item_export);

    // Driver -> Predictor
    driver.expected_port.connect(predictor.stim_imp);

    // Predictor -> Scoreboard (esperado)
    predictor.analysis_port.connect(expected_port);

    // Monitor -> Scoreboard (observado)
    monitor.analysis_port.connect(observed_port);
  endfunction

endclass

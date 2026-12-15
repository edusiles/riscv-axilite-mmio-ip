class dut_test extends uvm_test;
  `uvm_component_utils(dut_test)

  dut_env      env;
  dut_sequence seq;

  // --------------------------------------------------
  // Construtor
  // --------------------------------------------------
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  // --------------------------------------------------
  // Build phase
  // --------------------------------------------------
  function void build_phase(uvm_phase phase);
    virtual dut_if vif;
    bit enable_cov = 1;
    super.build_phase(phase);

    // Instancia o ambiente
    env = dut_env::type_id::create("env", this);

    // Obtem a virtual interface configurada externamente (tb_top.sv)
    if (!uvm_config_db#(virtual dut_if)::get(null, "", "vif", vif))
      `uvm_fatal("NOVIF", "Virtual interface nao configurada. Use uvm_config_db::set antes de run_test().")

    // Injeta a interface no agent
    uvm_config_db#(virtual dut_if)::set(this, "env.agent", "vif", vif);

    // Habilita ou desabilita o coletor de cobertura
    uvm_config_db#(bit)::set(this, "env", "enable_cov", enable_cov);
  endfunction

  // --------------------------------------------------
  // Run phase
  // --------------------------------------------------
  task run_phase(uvm_phase phase);
    phase.raise_objection(this);

    // Cria e inicia a sequência principal
    seq = dut_sequence::type_id::create("seq");
    if (seq == null)
      `uvm_fatal("NOSEQ", "Sequencia principal nao foi criada.")

    seq.program_q = '{
      32'h00500093, // addi x1, x0, 5
      32'h00A00113, // addi x2, x0, 10
      32'h002081B3, // add  x3, x1, x2
      32'h00302023, // sw   x3, 0(x0)
      32'h00002203, // lw   x4, 0(x0)
      32'h002081D3, // fadd.s f3, f1, f2
      32'h10208253, // fmul.s f4, f1, f2
      32'h00000013, // nop (addi x0, x0, 0)
      32'h00000013, // nop
      32'h00000013, // nop
      32'h00000013, // nop
      32'h00000013  // nop
    };

    seq.drain_cycles = 30;

    env.agent.predictor.preload_f_reg(1, 32'h40000000); // f1 = 2.0
    env.agent.predictor.preload_f_reg(2, 32'h40400000); // f2 = 3.0

    `uvm_info("TEST", "Iniciando sequencia principal", UVM_MEDIUM)
    seq.start(env.agent.sqr);

    phase.drop_objection(this);
  endtask
endclass

class dut_test extends uvm_test;
  `uvm_component_utils(dut_test)

  dut_env      env;
  dut_sequence seq;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    virtual dut_if vif;
    bit enable_cov = 1;
    super.build_phase(phase);

    env = dut_env::type_id::create("env", this);

    if (!uvm_config_db#(virtual dut_if)::get(null, "", "vif", vif))
      `uvm_fatal("NOVIF", "Virtual interface nao configurada. Use uvm_config_db::set antes de run_test().")

    uvm_config_db#(virtual dut_if)::set(this, "env.agent", "vif", vif);
    uvm_config_db#(virtual dut_if)::set(this, "env.axi_sb", "vif", vif);
    uvm_config_db#(bit)::set(this, "env", "enable_cov", enable_cov);
  endfunction

  task run_phase(uvm_phase phase);
    phase.raise_objection(this);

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
      32'h00000013, // nop
      32'h00000013, // nop
      32'h00000013, // nop
      32'h00000013, // nop
      32'h00000013  // nop
    };

    seq.drain_cycles = 30;

    env.agent.predictor.preload_f_reg(1, 32'h40000000);
    env.agent.predictor.preload_f_reg(2, 32'h40400000);

    `uvm_info("TEST", "Iniciando sequencia principal", UVM_MEDIUM)
    seq.start(env.agent.sqr);

    phase.drop_objection(this);
  endtask
endclass

// ============================================================================
// Teste UVM dedicado ao IP Bridge MMIO -> AXI4-Lite
// ============================================================================
class axi_mmio_test extends dut_test;
  `uvm_component_utils(axi_mmio_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    uvm_config_db#(bit)::set(this, "env", "enable_legacy_sb", 0);
    super.build_phase(phase);
  endfunction

  task run_phase(uvm_phase phase);
    virtual dut_if vif;
    phase.raise_objection(this);

    void'(uvm_config_db#(virtual dut_if)::get(null, "", "vif", vif));

    seq = dut_sequence::type_id::create("seq");

    // Programa RISC-V usando apenas addi, add, sw e lw (100% nativos na ALU)
    // Gera 0x8000_0000 em x1: addi x1, x0, -2048 (0xFFFFF800) + 20x (add x1, x1, x1)
    seq.program_q = '{
      32'h80000093, // addi x1, x0, -2048  -> x1 = 0xFFFF_F800 (-2^11)
      32'h001080B3, // 1:  add x1, x1, x1  -> 0xFFFF_F000
      32'h001080B3, // 2:  add x1, x1, x1  -> 0xFFFF_E000
      32'h001080B3, // 3:  add x1, x1, x1  -> 0xFFFF_C000
      32'h001080B3, // 4:  add x1, x1, x1  -> 0xFFFF_8000
      32'h001080B3, // 5:  add x1, x1, x1  -> 0xFFFF_0000
      32'h001080B3, // 6:  add x1, x1, x1  -> 0xFFFE_0000
      32'h001080B3, // 7:  add x1, x1, x1  -> 0xFFFC_0000
      32'h001080B3, // 8:  add x1, x1, x1  -> 0xFFF8_0000
      32'h001080B3, // 9:  add x1, x1, x1  -> 0xFFF0_0000
      32'h001080B3, // 10: add x1, x1, x1  -> 0xFFE0_0000
      32'h001080B3, // 11: add x1, x1, x1  -> 0xFFC0_0000
      32'h001080B3, // 12: add x1, x1, x1  -> 0xFF80_0000
      32'h001080B3, // 13: add x1, x1, x1  -> 0xFF00_0000
      32'h001080B3, // 14: add x1, x1, x1  -> 0xFE00_0000
      32'h001080B3, // 15: add x1, x1, x1  -> 0xFC00_0000
      32'h001080B3, // 16: add x1, x1, x1  -> 0xF800_0000
      32'h001080B3, // 17: add x1, x1, x1  -> 0xF000_0000
      32'h001080B3, // 18: add x1, x1, x1  -> 0xE000_0000
      32'h001080B3, // 19: add x1, x1, x1  -> 0xC000_0000
      32'h001080B3, // 20: add x1, x1, x1  -> 0x8000_0000 (Base MMIO!)
      32'h0AB00113, // addi x2, x0, 0xAB   -> x2 = 0x0000_00AB (Dado teste)
      32'h00100193, // addi x3, x0, 1      -> x3 = 0x0000_0001 (Enable Timer)
      32'h0020A023, // sw   x2, 0(x1)      -> Escreve 0xAB em 0x8000_0000 (reg0)
      32'h0030A423, // sw   x3, 8(x1)      -> Escreve 1 em 0x8000_0008 (liga Timer)
      32'h00202023, // sw   x2, 0(x0)      -> Escreve 0xAB na RAM interna (0x0000_0000)
      32'h0000A203, // lw   x4, 0(x1)      -> Lê de volta 0x8000_0000 para x4
      32'h00C0A283, // lw   x5, 12(x1)     -> Lê Timer em 0x8000_000C para x5
      32'h00002303, // lw   x6, 0(x0)      -> Lê da RAM interna (0x0000_0000) para x6
      32'h00000013, // nop
      32'h00000013, // nop
      32'h00000013, // nop
      32'h00000013, // nop
      32'h00000013  // nop
    };

    // Ciclos extras para absorver os stalls multi-ciclo do protocolo AXI-Lite
    seq.drain_cycles = 45;

    `uvm_info("AXI_TEST", "Iniciando teste de transacoes MMIO -> AXI4-Lite", UVM_LOW)
    seq.start(env.agent.sqr);

    // Checagem final dos registradores arquiteturais do RISC-V
    `uvm_info("AXI_REG_CHECK",
      $sformatf("x1 (Base)=0x%08h | x4 (Read reg0)=0x%08h | x5 (Timer)=0x%08h | x6 (RAM)=0x%08h",
                vif.x_regs[1], vif.x_regs[4], vif.x_regs[5], vif.x_regs[6]), UVM_LOW)

    if (vif.x_regs[4] !== 32'h0000_00AB)
      `uvm_error("AXI_CPU_FAIL", $sformatf("x4 esperado 0x000000AB, obtido 0x%08h", vif.x_regs[4]))
    else
      `uvm_info("AXI_CPU_PASS", "CPU leu 0x000000AB do escravo AXI-Lite com sucesso!", UVM_LOW)

    phase.drop_objection(this);
  endtask
endclass

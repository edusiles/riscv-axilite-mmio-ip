typedef class dut_scoreboard;

class dut_scoreboard_exp_imp_t extends uvm_analysis_imp#(dut_txn, dut_scoreboard);
  dut_scoreboard parent;

  function new(string name, dut_scoreboard parent);
    super.new(name, parent);
    this.parent = parent;
  endfunction

  virtual function void write(dut_txn t);
    if (this.parent != null)
      this.parent.write_expected(t);
  endfunction
endclass

class dut_scoreboard_act_imp_t extends uvm_analysis_imp#(dut_txn, dut_scoreboard);
  dut_scoreboard parent;

  function new(string name, dut_scoreboard parent);
    super.new(name, parent);
    this.parent = parent;
  endfunction

  virtual function void write(dut_txn t);
    if (this.parent != null)
      this.parent.write_actual(t);
  endfunction
endclass

class dut_scoreboard extends uvm_component;
  `uvm_component_utils(dut_scoreboard)

  function void write(dut_txn t);
    write_expected(t);
  endfunction

  dut_scoreboard_exp_imp_t expected_export;
  dut_scoreboard_act_imp_t actual_export;

  // Filas
  dut_txn expected_q[$];
  dut_txn actual_q[$];

  // contrador pra relatorio
  int unsigned cycle_count;
  int unsigned match_count;
  int unsigned mismatch_count;

  // ultimo dado observado nos bancos de registradores
  bit [31:0] last_act_x[32];
  bit [31:0] last_act_f[32];
  bit [31:0] last_exp_x[32];
  bit [31:0] last_exp_f[32];

  // --------------------------------------------------
  // Construtor
  // --------------------------------------------------
  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  // --------------------------------------------------
  // build_phase
  // --------------------------------------------------
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    expected_export = new("expected_export", this);
    actual_export   = new("actual_export", this);
    cycle_count = 0;
    match_count = 0;
    mismatch_count = 0;
  endfunction

  // --------------------------------------------------
  // Recebimento dos pacotes
  // --------------------------------------------------
  function void write_expected(dut_txn t);
    dut_txn copy = dut_txn::type_id::create("exp_copy");
    copy.copy(t);
    expected_q.push_back(copy);
  endfunction

  function void write_actual(dut_txn t);
    dut_txn copy = dut_txn::type_id::create("act_copy");
    copy.copy(t);
    actual_q.push_back(copy);
  endfunction

  // Comparacao
  task run_phase(uvm_phase phase);
    dut_txn exp, act;
    forever begin
      wait (expected_q.size() > 0 && actual_q.size() > 0);

      if (expected_q.size() > 100 || actual_q.size() > 100)
        `uvm_warning("QUEUE_OVERFLOW",
          "Scoreboard queues estao crescendo demais - possivel desalinhamento entre predictor e monitor")

      exp = expected_q.pop_front();
      act = actual_q.pop_front();

      compare_transactions(exp, act);
    end
  endtask

  task compare_transactions(dut_txn exp, dut_txn act);
    bit mismatch;
    string detail;
    int i;

    mismatch = 1'b0;
    detail   = "";

    if (exp.dado !== act.dado) begin
      mismatch = 1'b1;
      detail = {detail, $sformatf(" Dado: esperado=0x%08h observado=0x%08h;", exp.dado, act.dado)};
    end

    for (i = 0; i < 32; i++) begin
      if (exp.x_regs[i] !== act.x_regs[i]) begin
        mismatch = 1'b1;
        detail = {detail, $sformatf(" x%0d: esperado=0x%08h observado=0x%08h;", i, exp.x_regs[i], act.x_regs[i])};
      end
      if (exp.f_regs[i] !== act.f_regs[i]) begin
        mismatch = 1'b1;
        detail = {detail, $sformatf(" f%0d: esperado=0x%08h observado=0x%08h;", i, exp.f_regs[i], act.f_regs[i])};
      end
    end

    if (mismatch) begin
      mismatch_count++;
      `uvm_error("MISMATCH", $sformatf("Divergencia no ciclo %0d:%s", cycle_count, detail))
    end
    else begin
      match_count++;
      `uvm_info("MATCH", $sformatf("Ciclo %0d: previsto == observado (Dado=0x%08h)", cycle_count, exp.dado), UVM_HIGH)
    end

    last_act_x = act.x_regs;
    last_act_f = act.f_regs;
    last_exp_x = exp.x_regs;
    last_exp_f = exp.f_regs;

    cycle_count++;
  endtask

  // Relatorio final
  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("SCOREBOARD_SUMMARY",
      $sformatf("Ciclos comparados=%0d  OK=%0d  Divergencias=%0d",
                cycle_count, match_count, mismatch_count), UVM_LOW)

    if (mismatch_count == 0 && cycle_count > 0)
      `uvm_info("SCOREBOARD_SUMMARY", "RESULTADO: TODOS OS CICLOS BATERAM COM O PREDICTOR", UVM_LOW)
    else if (mismatch_count > 0)
      `uvm_error("SCOREBOARD_SUMMARY", $sformatf("RESULTADO: %0d DIVERGENCIA(S) ENCONTRADA(S)", mismatch_count))

    if (cycle_count > 0) begin
      `uvm_info("RESULTADOS", "==========RESULTADOS==========", UVM_LOW)
      `uvm_info("RESULTADOS", $sformatf("x1 = %08h  esperado %08h", last_act_x[1], last_exp_x[1]), UVM_LOW)
      `uvm_info("RESULTADOS", $sformatf("x2 = %08h  esperado %08h", last_act_x[2], last_exp_x[2]), UVM_LOW)
      `uvm_info("RESULTADOS", $sformatf("x3 = %08h  esperado %08h", last_act_x[3], last_exp_x[3]), UVM_LOW)
      `uvm_info("RESULTADOS", $sformatf("x4 = %08h  esperado %08h", last_act_x[4], last_exp_x[4]), UVM_LOW)
      `uvm_info("RESULTADOS", $sformatf("f1 = %08h  esperado %08h", last_act_f[1], last_exp_f[1]), UVM_LOW)
      `uvm_info("RESULTADOS", $sformatf("f2 = %08h  esperado %08h", last_act_f[2], last_exp_f[2]), UVM_LOW)
      `uvm_info("RESULTADOS", $sformatf("f3 = %08h  esperado %08h", last_act_f[3], last_exp_f[3]), UVM_LOW)
      `uvm_info("RESULTADOS", $sformatf("f4 = %08h  esperado %08h", last_act_f[4], last_exp_f[4]), UVM_LOW)
    end
  endfunction
endclass

class dut_sequence extends uvm_sequence #(dut_txn);
  `uvm_object_utils(dut_sequence)

  bit [31:0] program_q[];

  int drain_cycles = 8;

  function new(string name = "dut_sequence");
    super.new(name);
  endfunction

  task load_program();
    dut_txn tx;
    `uvm_info(get_type_name(),
      $sformatf("Carregando %0d instrucoes na memoria de programa", program_q.size()), UVM_LOW)

    for (int i = 0; i < program_q.size(); i++) begin
      tx = dut_txn::type_id::create($sformatf("load_instr_%0d", i));
      tx.kind      = dut_txn::LOAD_INSTR;
      tx.addr_inst = i * 4;
      tx.instr     = program_q[i];
      start_item(tx);
      finish_item(tx);
    end

    `uvm_info(get_type_name(), "Carregamento do programa concluido", UVM_LOW)
  endtask

  task run_cycles(int n);
    dut_txn tx;
    for (int i = 0; i < n; i++) begin
      tx = dut_txn::type_id::create($sformatf("run_cycle_%0d", i));
      tx.kind = dut_txn::RUN_CYCLE;
      start_item(tx);
      finish_item(tx);
    end
  endtask

  virtual task body();
    int total_run_cycles;

    if (program_q.size() == 0)
      `uvm_warning(get_type_name(),
        "program_q vazio - nenhuma instrucao sera carregada. Configure dut_sequence::program_q antes de iniciar a sequence.")

    // carga do programa (we=1)
    load_program();

    // execucao (we=0)
    total_run_cycles = program_q.size() + drain_cycles;
    `uvm_info(get_type_name(),
      $sformatf("Executando o programa por %0d ciclos de clk", total_run_cycles), UVM_LOW)
    run_cycles(total_run_cycles);

    `uvm_info(get_type_name(), "Sequence finalizada", UVM_LOW)
  endtask
endclass

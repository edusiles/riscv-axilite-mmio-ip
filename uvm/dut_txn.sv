class dut_txn extends uvm_sequence_item;
  `uvm_object_utils(dut_txn)

  // LOAD_INSTR: carrega uma instrucao na memoria de programa
  // RUN_CYCLE: avanca o pipeline em um ciclo de clk
  typedef enum bit { LOAD_INSTR, RUN_CYCLE } kind_e;

  // campos de estimulo (drive)
  rand kind_e       kind;
  rand bit [31:0]   addr_inst;   // valido apenas quando kind == LOAD_INSTR
  rand bit [31:0]   instr;       // instrucao RV32 a ser carregada (kind == LOAD_INSTR)

  // campos observados / resposta do DUT
  bit [31:0] dado;               // saida observada (Dado) apos um RUN_CYCLE

  // captura banco de registradores no instante da amostra
  bit [31:0] x_regs[32];
  bit [31:0] f_regs[32];

  bit [31:0] instr_probe; // pega a instrucao no estágio ID pra cobertura

  function new(string name = "dut_txn");
    super.new(name);
  endfunction

  // Metodo copy obrigatorio para propagacao correta
  function void copy(uvm_object rhs);
    dut_txn tx;
    if (!$cast(tx, rhs)) begin
      `uvm_warning("COPY_FAIL", "Falha ao fazer cast em dut_txn::copy")
      return;
    end
    this.kind      = tx.kind;
    this.addr_inst = tx.addr_inst;
    this.instr     = tx.instr;
    this.dado      = tx.dado;
    this.x_regs    = tx.x_regs;
    this.f_regs    = tx.f_regs;
    this.instr_probe = tx.instr_probe;
  endfunction

  function string convert2string();
    if (kind == LOAD_INSTR)
      return $sformatf("LOAD_INSTR addr_inst=0x%08h instr=0x%08h", addr_inst, instr);
    else
      return $sformatf("RUN_CYCLE  dado=0x%08h", dado);
  endfunction
endclass

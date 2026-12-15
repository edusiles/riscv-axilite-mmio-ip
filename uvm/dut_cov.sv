class dut_cov extends uvm_subscriber#(dut_txn);
  `uvm_component_utils(dut_cov)

  // Opcodes RV32IF relevantes para este DUT
  localparam bit [6:0] OP_LOAD     = 7'b0000011;
  localparam bit [6:0] OP_STORE    = 7'b0100011;
  localparam bit [6:0] OP_RTYPE    = 7'b0110011;
  localparam bit [6:0] OP_ITYPE    = 7'b0010011;
  localparam bit [6:0] OP_BRANCH   = 7'b1100011;
  localparam bit [6:0] OP_LOAD_FP  = 7'b0000111;
  localparam bit [6:0] OP_STORE_FP = 7'b0100111;
  localparam bit [6:0] OP_FP       = 7'b1010011;

  // Mirror fields from the transaction
  bit [31:0] dado;
  bit [6:0]  opcode;
  bit [6:0]  funct7;

  covergroup dut_cg;
    option.per_instance = 1;

    cp_opcode: coverpoint opcode {
      bins load     = {OP_LOAD};
      bins store    = {OP_STORE};
      bins rtype    = {OP_RTYPE};
      bins itype    = {OP_ITYPE};
      bins branch   = {OP_BRANCH};
      bins load_fp  = {OP_LOAD_FP};
      bins store_fp = {OP_STORE_FP};
      bins op_fp    = {OP_FP};
      bins others   = default;
    }

    cp_fpu_op: coverpoint funct7 iff (opcode == OP_FP) {
      bins fadd_s    = {7'b0000000};
      bins fmul_s    = {7'b0001000};
      bins fcvt_w_s  = {7'b1100000};
      bins fcvt_s_w  = {7'b1101000};
      bins others_fp = default;
    }

    cp_dado_nonzero: coverpoint (dado != 32'd0) {
      bins dado_zero    = {0};
      bins dado_nonzero = {1};
    }

    cross_opcode_fpu: cross cp_opcode, cp_fpu_op;
  endgroup

  function new(string name = "dut_cov", uvm_component parent = null);
    super.new(name, parent);
    dut_cg = new();
  endfunction

  // --- write() chamado automaticamente quando monitor publica ---
  function void write(dut_txn t);
    dado   = t.dado;
    opcode = t.instr_probe[6:0];
    funct7 = t.instr_probe[31:25];
    dut_cg.sample();
  endfunction

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info(get_type_name(),
      $sformatf("Cobertura de opcode: %0.2f%%", dut_cg.cp_opcode.get_coverage()), UVM_LOW)
    `uvm_info(get_type_name(),
      $sformatf("Cobertura de sub-operacao FPU: %0.2f%%", dut_cg.cp_fpu_op.get_coverage()), UVM_LOW)
    `uvm_info(get_type_name(),
      $sformatf("Cobertura de Dado != 0: %0.2f%%", dut_cg.cp_dado_nonzero.get_coverage()), UVM_LOW)
    `uvm_info(get_type_name(),
      $sformatf("Cobertura cruzada opcode x FPU: %0.2f%%", dut_cg.cross_opcode_fpu.get_coverage()), UVM_LOW)
    `uvm_info(get_type_name(),
      $sformatf("Cobertura total da instancia: %0.2f%%", dut_cg.get_inst_coverage()), UVM_LOW)
  endfunction
endclass

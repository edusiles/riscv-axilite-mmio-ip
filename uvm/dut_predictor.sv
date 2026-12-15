class dut_predictor extends uvm_component;
  `uvm_component_utils(dut_predictor)

  uvm_analysis_imp#(dut_txn, dut_predictor) stim_imp;
  uvm_analysis_port#(dut_txn) analysis_port;

  // DEPTH=1024 em instruction_memory.v/data_memory_FPU.v.
  bit [31:0] imem[1024];
  bit [31:0] dmem[1024];

  // Bancos de registradores previstos
  bit [31:0] x_regs[32];
  bit [31:0] f_regs[32];

  bit [31:0] pc;

  // IF/ID
  bit [31:0] ifid_pc, ifid_instr;

  // ID/EX
  typedef struct packed {
    bit [31:0] pc;
    bit [31:0] rs1_data, rs2_data, frs1_data, frs2_data, imm;
    bit [4:0]  rs1, rs2, rd;
    bit [2:0]  funct3;
    bit [6:0]  funct7;
    bit        RegWrite, ResultSrc, MemWrite, ALUSrc, Branch;
    bit [2:0]  ALUControl, MemOp;
    bit        UseFPU, FRegWrite, ReadDataFromF, WriteResultToF, StoreDataFromF, XResultFromFPU;
    bit [2:0]  FPUControl;
  } idex_t;
  idex_t idex;

  // EX/MEM
  typedef struct packed {
    bit        RegWrite, ResultSrc, MemWrite;
    bit [2:0]  MemOp;
    bit [4:0]  rd;
    bit [31:0] alu_result, fpu_result, ex_result;
    bit        FRegWrite, WriteResultToF, XResultFromFPU;
  } exmem_t;
  exmem_t exmem;

  // MEM/WB
  typedef struct packed {
    bit [31:0] read_data, alu_result;
    bit [4:0]  rd;
    bit        RegWrite, ResultSrc, XResultFromFPU;
  } memwb_t;
  memwb_t memwb;

  // Registrador paralelo extra do caminho F (nosso topo rtl)
  bit FRegWrite_w_r, WriteResultToF_w_r;

  // Saida prevista do ciclo mais recente
  bit [31:0] last_dado;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    stim_imp      = new("stim_imp", this);
    analysis_port = new("analysis_port", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    reset_model();
  endfunction

  function void reset_model();
    int i;

    pc = 32'd0;
    ifid_pc = 32'd0; ifid_instr = 32'd0;
    idex  = '0;
    exmem = '0;
    memwb = '0;
    FRegWrite_w_r = 1'b0;
    WriteResultToF_w_r = 1'b0;
    last_dado = 32'd0;

    for (i = 0; i < 32; i++) begin
      x_regs[i] = 32'd0;
      f_regs[i] = 32'd0;
    end
    for (i = 0; i < 1024; i++) begin
      imem[i] = 32'd0;
      dmem[i] = 32'd0;
    end

    // Valores iniciais da Data Memory
    dmem[0] = 32'h12345678;
    dmem[1] = 32'h89ABCDEF;
    dmem[2] = 32'h00000000;
    dmem[3] = 32'hFFFFFFFF;
  endfunction

  function void preload_f_reg(int idx, bit [31:0] value);
    if (idx > 0 && idx < 32)
      f_regs[idx] = value;
  endfunction

  function void write(dut_txn t);
    dut_txn pred;

    if (t.kind == dut_txn::LOAD_INSTR) begin
      imem[t.addr_inst[11:2]] = t.instr;
    end
    else begin // RUN_CYCLE
      step();

      pred = dut_txn::type_id::create("pred");
      pred.kind   = dut_txn::RUN_CYCLE;
      pred.dado   = last_dado;
      pred.x_regs = x_regs;
      pred.f_regs = f_regs;
      analysis_port.write(pred);
    end
  endfunction

  // ============ Decodificadores (porte literal do RTL) ===============
  // main_decoder.v
  function automatic void decode_main(
    input  bit [6:0] op,
    output bit RegWrite, output bit [1:0] ImmSrc, output bit ALUSrc,
    output bit MemWrite, output bit ResultSrc, output bit Branch,
    output bit [1:0] ALUOp
  );
    bit [8:0] instruction;
    case (op)
      7'b0000011: instruction = 9'b1_00_1_0_1_0_00; // lw
      7'b0100011: instruction = 9'b0_01_1_1_0_0_00; // sw
      7'b0110011: instruction = 9'b1_00_0_0_0_0_10; // R-type
      7'b0010011: instruction = 9'b1_00_1_0_0_0_10; // I-type ALU
      7'b1100011: instruction = 9'b0_10_0_0_0_1_01; // beq
      default:    instruction = 9'b0_00_0_0_0_0_00;
    endcase
    RegWrite  = instruction[8];
    ImmSrc    = instruction[7:6];
    ALUSrc    = instruction[5];
    MemWrite  = instruction[4];
    ResultSrc = instruction[3];
    Branch    = instruction[2];
    ALUOp     = instruction[1:0];
  endfunction

  // alu_decoder.v
  function automatic bit [2:0] decode_alu(bit [1:0] ALUOp, bit [2:0] funct3, bit funct7_5, bit op_5);
    bit [2:0] ALUControl;
    ALUControl = 3'b000;
    case (ALUOp)
      2'b00: ALUControl = 3'b000;
      2'b01: ALUControl = 3'b001;
      2'b10: begin
        case (funct3)
          3'b000:  ALUControl = (op_5 && funct7_5) ? 3'b001 : 3'b000;
          3'b010:  ALUControl = 3'b101;
          3'b110:  ALUControl = 3'b011;
          3'b111:  ALUControl = 3'b010;
          default: ALUControl = 3'b000;
        endcase
      end
      default: ALUControl = 3'b000;
    endcase
    return ALUControl;
  endfunction

  // bloco MemOp de control_unit_fl.v
  function automatic void decode_memop(input bit [6:0] op, input bit [2:0] funct3, output bit [2:0] MemOp);
    MemOp = 3'b000;
    case (op)
      7'b0000011: begin // loads
        case (funct3)
          3'b000:  MemOp = 3'b001; // LB
          3'b001:  MemOp = 3'b010; // LH
          3'b010:  MemOp = 3'b000; // LW
          3'b100:  MemOp = 3'b011; // LBU
          3'b101:  MemOp = 3'b100; // LHU
          default: ;
        endcase
      end
      7'b0100011: begin // stores
        case (funct3)
          3'b000:  MemOp = 3'b001; // SB
          3'b001:  MemOp = 3'b010; // SH
          3'b010:  MemOp = 3'b000; // SW
          default: ;
        endcase
      end
      default: ;
    endcase
  endfunction

  // bloco FPU CONTROL de control_unit_fl.v
  function automatic void decode_fpu_ctrl(
    input  bit [6:0] op, input bit [2:0] funct3, input bit [6:0] funct7,
    output bit UseFPU, output bit FRegWrite, output bit ReadDataFromF,
    output bit WriteResultToF, output bit StoreDataFromF, output bit XResultFromFPU,
    output bit [2:0] FPUControl
  );
    UseFPU = 0; FRegWrite = 0; ReadDataFromF = 0;
    WriteResultToF = 0; StoreDataFromF = 0; XResultFromFPU = 0; FPUControl = 0;

    case (op)
      7'b0000111: begin // OP_LOAD_FP (flw)
        if (funct3 == 3'b010) begin
          FRegWrite = 1; WriteResultToF = 1;
        end
      end
      7'b0100111: begin // OP_STORE_FP (fsw)
        if (funct3 == 3'b010) StoreDataFromF = 1;
      end
      7'b1010011: begin // OP_FP
        case (funct7)
          7'b0000000: begin // fadd.s
            UseFPU = 1; FRegWrite = 1; ReadDataFromF = 1; WriteResultToF = 1; FPUControl = 3'b000;
          end
          7'b0001000: begin // fmul.s
            UseFPU = 1; FRegWrite = 1; ReadDataFromF = 1; WriteResultToF = 1; FPUControl = 3'b001;
          end
          7'b1100000: begin // fcvt.w.s
            UseFPU = 1; ReadDataFromF = 1; XResultFromFPU = 1; FPUControl = 3'b011;
          end
          7'b1101000: begin // fcvt.s.w
            UseFPU = 1; FRegWrite = 1; WriteResultToF = 1; FPUControl = 3'b010;
          end
          default: ;
        endcase
      end
      default: ;
    endcase
  endfunction

  // extend.v
  function automatic bit [31:0] compute_imm(bit [31:0] instr, bit [1:0] ImmSrc);
    bit [31:0] imm;
    case (ImmSrc)
      2'b00: imm = {{20{instr[31]}}, instr[31:20]};
      2'b01: imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};
      2'b10: imm = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
      default: imm = 32'b0;
    endcase
    return imm;
  endfunction

  // alu.v
  function automatic bit [31:0] compute_alu(bit [31:0] a, bit [31:0] b, bit [2:0] ctrl);
    bit [31:0] result;
    case (ctrl)
      3'b000:  result = a + b;
      3'b001:  result = a - b;
      3'b010:  result = a & b;
      3'b011:  result = a | b;
      3'b101:  result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
      default: result = 32'b0;
    endcase
    return result;
  endfunction

  // forwarding_control_RV32IF.v
  function automatic void forwarding_control(
    input  bit RegWrite_EXMEM, input bit RegWrite_MEMWB,
    input  bit [4:0] rd_EXMEM, input bit [4:0] rd_MEMWB,
    input  bit [4:0] rs1_IDEX, input bit [4:0] rs2_IDEX,
    output bit [1:0] operand_a_sel, output bit [1:0] operand_b_sel,
    output bit [1:0] fpu_operand_a_sel, output bit [1:0] fpu_operand_b_sel
  );
    operand_a_sel = 2'b00; operand_b_sel = 2'b00;
    fpu_operand_a_sel = 2'b00; fpu_operand_b_sel = 2'b00;

    if (RegWrite_EXMEM && rd_EXMEM != 5'd0 && rd_EXMEM == rs1_IDEX)
      operand_a_sel = 2'b01;
    else if (RegWrite_MEMWB && rd_MEMWB != 5'd0 && rd_MEMWB == rs1_IDEX)
      operand_a_sel = 2'b10;

    if (RegWrite_EXMEM && rd_EXMEM != 5'd0 && rd_EXMEM == rs2_IDEX)
      operand_b_sel = 2'b01;
    else if (RegWrite_MEMWB && rd_MEMWB != 5'd0 && rd_MEMWB == rs2_IDEX)
      operand_b_sel = 2'b10;

    if (RegWrite_EXMEM && rd_EXMEM != 5'd0 && rd_EXMEM == rs1_IDEX)
      fpu_operand_a_sel = 2'b01;
    else if (RegWrite_MEMWB && rd_MEMWB != 5'd0 && rd_MEMWB == rs1_IDEX)
      fpu_operand_a_sel = 2'b10;

    if (RegWrite_EXMEM && rd_EXMEM != 5'd0 && rd_EXMEM == rs2_IDEX)
      fpu_operand_b_sel = 2'b01;
    else if (RegWrite_MEMWB && rd_MEMWB != 5'd0 && rd_MEMWB == rs2_IDEX)
      fpu_operand_b_sel = 2'b10;
  endfunction

  // ===================== FPU ========================
  function automatic bit [31:0] fpu_add_sub(bit [31:0] a, bit [31:0] b, bit op);
    shortreal fa, fb, fr;
    fa = $bitstoshortreal(a);
    fb = $bitstoshortreal(b);
    fr = op ? (fa - fb) : (fa + fb);
    return $shortrealtobits(fr);
  endfunction

  function automatic bit [31:0] fpu_mul(bit [31:0] a, bit [31:0] b);
    shortreal fa, fb, fr;
    fa = $bitstoshortreal(a);
    fb = $bitstoshortreal(b);
    fr = fa * fb;
    return $shortrealtobits(fr);
  endfunction

  function automatic bit [31:0] fpu_fp2int(bit [31:0] a);
    shortreal fa;
    int ir;
    bit [31:0] b;
    fa = $bitstoshortreal(a);
    ir = int'(fa);
    b  = ir;
    return b;
  endfunction

  function automatic bit [31:0] fpu_int2fp(bit [31:0] a);
    shortreal fr;
    fr = shortreal'($signed(a));
    return $shortrealtobits(fr);
  endfunction

  // decode_fpu_ctrl
  function automatic bit [31:0] compute_fpu(bit [31:0] A, bit [31:0] B, bit [4:0] sel);
    bit [31:0] result;
    case (sel)
      5'd4:    result = fpu_add_sub(A, B, 1'b0); // fadd.s
      5'd6:    result = fpu_mul(A, B);           // fmul.s
      5'd14:   result = fpu_int2fp(A);           // fcvt.s.w
      5'd15:   result = fpu_fp2int(A);           // fcvt.w.s
      default: result = 32'd0;
    endcase
    return result;
  endfunction

  // data_memory_FPU.v
  function automatic bit [31:0] dmem_read(bit [31:0] a, bit [2:0] memop);
    bit [9:0]  addr_word;
    bit [31:0] word_data;
    bit [7:0]  byte_data;
    bit [15:0] half_data;
    bit [31:0] rd;

    addr_word = a[11:2];
    word_data = dmem[addr_word];

    case (a[1:0])
      2'b00: byte_data = word_data[7:0];
      2'b01: byte_data = word_data[15:8];
      2'b10: byte_data = word_data[23:16];
      2'b11: byte_data = word_data[31:24];
    endcase

    case (a[1])
      1'b0: half_data = word_data[15:0];
      1'b1: half_data = word_data[31:16];
    endcase

    case (memop)
      3'b000:  rd = word_data;
      3'b001:  rd = {{24{byte_data[7]}}, byte_data};
      3'b010:  rd = {{16{half_data[15]}}, half_data};
      3'b011:  rd = {24'b0, byte_data};
      3'b100:  rd = {16'b0, half_data};
      default: rd = word_data;
    endcase
    return rd;
  endfunction

  // data_memory_FPU.v
  function automatic void dmem_write(bit we, bit [31:0] a, bit [2:0] memop, bit [31:0] wd);
    bit [9:0] addr_word;
    addr_word = a[11:2];
    if (we) begin
      case (memop)
        3'b000: dmem[addr_word] = wd;
        3'b001: begin
          case (a[1:0])
            2'b00: dmem[addr_word][7:0]   = wd[7:0];
            2'b01: dmem[addr_word][15:8]  = wd[7:0];
            2'b10: dmem[addr_word][23:16] = wd[7:0];
            2'b11: dmem[addr_word][31:24] = wd[7:0];
          endcase
        end
        3'b010: begin
          case (a[1])
            1'b0: dmem[addr_word][15:0]  = wd[15:0];
            1'b1: dmem[addr_word][31:16] = wd[15:0];
          endcase
        end
        default: ;
      endcase
    end
  endfunction

  function automatic void step();
    bit [31:0] instr_if, pc_plus4;
    bit [6:0]  op_d, funct7_d;
    bit [4:0]  rs1_d, rs2_d, rd_d;
    bit [2:0]  funct3_d;
    bit [31:0] rd1_d, rd2_d, frd1_d, frd2_d;
    bit        RegWrite_base_d, ALUSrc_d, MemWrite_d, ResultSrc_d, Branch_d;
    bit [1:0]  ImmSrc_d, ALUOp_d;
    bit [2:0]  ALUControl_d, MemOp_d;
    bit        UseFPU_d, FRegWrite_d, ReadDataFromF_d, WriteResultToF_d, StoreDataFromF_d, XResultFromFPU_d;
    bit [2:0]  FPUControl_d;
    bit        RegWrite_d;
    bit [31:0] immext_d;

    bit [31:0] wb_data_common_fwd;

    bit [1:0]  operand_a_sel, operand_b_sel, fpu_operand_a_sel, fpu_operand_b_sel;
    bit [31:0] alu_operand_a, alu_operand_b, fpu_operand_a, fpu_operand_b;
    bit [31:0] SrcB_e, alu_result_e, fpu_result_e, ex_result_e, store_data_e;
    bit        Zero_e, PCSrc_e;
    bit [31:0] PCTarget_e, pc_next_val;
    bit [4:0]  fpu_sel_e;
    bit [31:0] fpu_srcA_e, fpu_srcB_e;

    bit [31:0] ifid_pc_next, ifid_instr_next;
    idex_t  idex_next;
    exmem_t exmem_next;
    memwb_t memwb_next;
    bit FRegWrite_w_r_next, WriteResultToF_w_r_next;

    bit [31:0] ReadData_m_pre;
    bit [31:0] dado_fresh;

    bit [31:0] wb_data_common_wr, Result_w, result_w_f;
    bit        RegWrite_w, FRegWrite_w;

    // IF
    instr_if = imem[pc[11:2]];
    pc_plus4 = pc + 32'd4;

    // ID
    op_d     = ifid_instr[6:0];
    rd_d     = ifid_instr[11:7];
    funct3_d = ifid_instr[14:12];
    rs1_d    = ifid_instr[19:15];
    rs2_d    = ifid_instr[24:20];
    funct7_d = ifid_instr[31:25];

    rd1_d  = (rs1_d == 5'd0) ? 32'd0 : x_regs[rs1_d];
    rd2_d  = (rs2_d == 5'd0) ? 32'd0 : x_regs[rs2_d];
    frd1_d = (rs1_d == 5'd0) ? 32'd0 : f_regs[rs1_d];
    frd2_d = (rs2_d == 5'd0) ? 32'd0 : f_regs[rs2_d];

    decode_main(op_d, RegWrite_base_d, ImmSrc_d, ALUSrc_d, MemWrite_d, ResultSrc_d, Branch_d, ALUOp_d);
    ALUControl_d = decode_alu(ALUOp_d, funct3_d, funct7_d[5], op_d[5]);
    decode_fpu_ctrl(op_d, funct3_d, funct7_d, UseFPU_d, FRegWrite_d, ReadDataFromF_d,
                     WriteResultToF_d, StoreDataFromF_d, XResultFromFPU_d, FPUControl_d);
    decode_memop(op_d, funct3_d, MemOp_d);

    RegWrite_d = RegWrite_base_d | XResultFromFPU_d;
    immext_d   = compute_imm(ifid_instr, ImmSrc_d);

    // WB-PARA-FORWARDING
    wb_data_common_fwd = memwb.ResultSrc ? memwb.read_data : memwb.alu_result;

    // EX
    forwarding_control(exmem.RegWrite, memwb.RegWrite, exmem.rd, memwb.rd,
                        idex.rs1, idex.rs2,
                        operand_a_sel, operand_b_sel, fpu_operand_a_sel, fpu_operand_b_sel);

    alu_operand_a = (operand_a_sel == 2'b00) ? idex.rs1_data :
                     (operand_a_sel == 2'b01) ? exmem.alu_result : wb_data_common_fwd;
    alu_operand_b = (operand_b_sel == 2'b00) ? idex.rs2_data :
                     (operand_b_sel == 2'b01) ? exmem.alu_result : wb_data_common_fwd;

    fpu_operand_a = (fpu_operand_a_sel == 2'b00) ? idex.frs1_data :
                     (fpu_operand_a_sel == 2'b01) ? exmem.fpu_result : wb_data_common_fwd;
    fpu_operand_b = (fpu_operand_b_sel == 2'b00) ? idex.frs2_data :
                     (fpu_operand_b_sel == 2'b01) ? exmem.fpu_result : wb_data_common_fwd;

    SrcB_e       = idex.ALUSrc ? idex.imm : alu_operand_b;
    alu_result_e = compute_alu(alu_operand_a, SrcB_e, idex.ALUControl);
    Zero_e       = (alu_result_e == 32'd0);

    PCTarget_e  = idex.pc + idex.imm;
    PCSrc_e     = idex.Branch & Zero_e;
    pc_next_val = PCSrc_e ? PCTarget_e : pc_plus4;

    fpu_sel_e = (idex.FPUControl == 3'b000) ? 5'd4  :
                (idex.FPUControl == 3'b001) ? 5'd6  :
                (idex.FPUControl == 3'b010) ? 5'd14 :
                (idex.FPUControl == 3'b011) ? 5'd15 : 5'd0;

    fpu_srcA_e = idex.ReadDataFromF ? fpu_operand_a : alu_operand_a;
    fpu_srcB_e = idex.ReadDataFromF ? fpu_operand_b : 32'd0;
    fpu_result_e = compute_fpu(fpu_srcA_e, fpu_srcB_e, fpu_sel_e);

    ex_result_e = idex.UseFPU ? fpu_result_e : alu_result_e;

    store_data_e = idex.StoreDataFromF ? fpu_operand_b : alu_operand_b;

    ifid_pc_next    = pc;
    ifid_instr_next = instr_if;

    idex_next.pc              = ifid_pc;
    idex_next.rs1_data        = rd1_d;
    idex_next.rs2_data        = rd2_d;
    idex_next.frs1_data       = frd1_d;
    idex_next.frs2_data       = frd2_d;
    idex_next.imm             = immext_d;
    idex_next.rs1             = rs1_d;
    idex_next.rs2             = rs2_d;
    idex_next.rd              = rd_d;
    idex_next.funct3          = funct3_d;
    idex_next.funct7          = funct7_d;
    idex_next.RegWrite        = RegWrite_d;
    idex_next.ResultSrc       = ResultSrc_d;
    idex_next.MemWrite        = MemWrite_d;
    idex_next.ALUSrc          = ALUSrc_d;
    idex_next.Branch          = Branch_d;
    idex_next.ALUControl      = ALUControl_d;
    idex_next.MemOp           = MemOp_d;
    idex_next.UseFPU          = UseFPU_d;
    idex_next.FRegWrite       = FRegWrite_d;
    idex_next.ReadDataFromF   = ReadDataFromF_d;
    idex_next.WriteResultToF  = WriteResultToF_d;
    idex_next.StoreDataFromF  = StoreDataFromF_d;
    idex_next.XResultFromFPU  = XResultFromFPU_d;
    idex_next.FPUControl      = FPUControl_d;

    exmem_next.RegWrite       = idex.RegWrite;
    exmem_next.ResultSrc      = idex.ResultSrc;
    exmem_next.MemWrite       = idex.MemWrite;
    exmem_next.MemOp          = idex.MemOp;
    exmem_next.rd             = idex.rd;
    exmem_next.alu_result     = alu_result_e;
    exmem_next.fpu_result     = fpu_result_e;
    exmem_next.ex_result      = ex_result_e;
    exmem_next.FRegWrite      = idex.FRegWrite;
    exmem_next.WriteResultToF = idex.WriteResultToF;
    exmem_next.XResultFromFPU = idex.XResultFromFPU;

    ReadData_m_pre = dmem_read(exmem.ex_result, exmem.MemOp);

    memwb_next.read_data      = ReadData_m_pre;
    memwb_next.alu_result     = exmem.ex_result;
    memwb_next.rd             = exmem.rd;
    memwb_next.RegWrite       = exmem.RegWrite;
    memwb_next.ResultSrc      = exmem.ResultSrc;
    memwb_next.XResultFromFPU = exmem.XResultFromFPU;

    FRegWrite_w_r_next      = exmem.FRegWrite;
    WriteResultToF_w_r_next = exmem.WriteResultToF;

    // MEM ESCRITA
    dmem_write(exmem.MemWrite, exmem.ex_result, exmem.MemOp, store_data_e);
    
    // EX/MEM
    dado_fresh = dmem_read(ex_result_e, idex.MemOp);
    last_dado  = dado_fresh;

    // WB ESCRITA NOS REGFILES
    wb_data_common_wr = memwb_next.ResultSrc ? memwb_next.read_data : memwb_next.alu_result;
    Result_w          = wb_data_common_wr;
    RegWrite_w        = memwb_next.RegWrite | memwb_next.XResultFromFPU;
    FRegWrite_w       = FRegWrite_w_r_next & WriteResultToF_w_r_next;
    result_w_f        = wb_data_common_wr;

    if (RegWrite_w && memwb_next.rd != 5'd0)
      x_regs[memwb_next.rd] = Result_w;

    if (FRegWrite_w && memwb_next.rd != 5'd0)
      f_regs[memwb_next.rd] = result_w_f;

    pc = pc_next_val;
    ifid_pc = ifid_pc_next;
    ifid_instr = ifid_instr_next;
    idex  = idex_next;
    exmem = exmem_next;
    memwb = memwb_next;
    FRegWrite_w_r = FRegWrite_w_r_next;
    WriteResultToF_w_r = WriteResultToF_w_r_next;
  endfunction
endclass

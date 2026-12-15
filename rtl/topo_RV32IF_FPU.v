module topo_RV32IF_FPU (
    input clk,
    input rst,

    // interface exigida para UVM / carregamento de programa
    input clk_load,
    input we,
    input [31:0] ADDR_INST,
    input [31:0] Instrucoes,

    output [31:0] dado
);

    // =====================================================
    // IF
    // =====================================================
    wire [31:0] pc;
    wire [31:0] pc_next;
    wire [31:0] pc_plus4;
    wire [31:0] instr_if;

    // =====================================================
    // hazard & MMIO stall control
    // =====================================================
    wire stall_mem;
    wire stall_f;
    wire stall_d;
    wire flush_e;
    wire flush_d;

    assign stall_f = stall_mem;
    assign stall_d = stall_mem;
    assign flush_e = 1'b0;
    assign flush_d = 1'b0;

    // =====================================================
    // PC
    // =====================================================
    pc PC (
        .clk(clk),
        .rst(rst),
        .enable(~stall_f),
        .pc_next(pc_next),
        .pc(pc)
    );

    adder PC_PLUS4 (
        .a(pc),
        .b(32'd4),
        .y(pc_plus4)
    );

    instruction_memory IMEM (
        .clk_load(clk_load),
        .we(we),
        .pc(pc),
        .ADDR_INST(ADDR_INST),
        .Instrucoes(Instrucoes),
        .rd(instr_if)
    );

    // =====================================================
    // IF/ID
    // =====================================================
    wire [31:0] ifid_pc;
    wire [31:0] ifid_instr;

    IF_ID IF_ID_REG (
        .clk(clk),
        .rst(rst),
        .stall(stall_d),
        .flush(flush_d & ~stall_mem),

        .pc_in(pc),
        .instr_in(instr_if),

        .pc_out(ifid_pc),
        .instr_out(ifid_instr)
    );

    // =====================================================
    // ID - decode
    // =====================================================
    wire [6:0] op_d;
    wire [4:0] rs1_d;
    wire [4:0] rs2_d;
    wire [4:0] rd_d;
    wire [2:0] funct3_d;
    wire [6:0] funct7_d;

    assign op_d     = ifid_instr[6:0];
    assign rd_d     = ifid_instr[11:7];
    assign funct3_d = ifid_instr[14:12];
    assign rs1_d    = ifid_instr[19:15];
    assign rs2_d    = ifid_instr[24:20];
    assign funct7_d = ifid_instr[31:25];

    // =====================================================
    // WB wires
    // =====================================================
    wire        RegWrite_base_w;
    wire        ResultSrc_w;
    wire [4:0]  rd_w;
    wire [31:0] read_data_w;
    wire [31:0] alu_result_w;

    wire        RegWrite_w;
    wire [31:0] Result_w;

    wire        FRegWrite_w;
    wire [31:0] result_w_f;

    reg         FRegWrite_w_r;
    reg         WriteResultToF_w_r;

    // =====================================================
    // Register files
    // =====================================================
    wire [31:0] rd1_d;
    wire [31:0] rd2_d;

    wire [31:0] frd1_d;
    wire [31:0] frd2_d;

    regfile_X RF_X (
        .clk(clk),
        .rst(rst),
        .we3(RegWrite_w & ~stall_mem),
        .ra1(rs1_d),
        .ra2(rs2_d),
        .wa3(rd_w),
        .wd3(Result_w),
        .rd1(rd1_d),
        .rd2(rd2_d)
    );

    regfile_f RF_F (
        .clk(clk),
        .rst(rst),
        .we(FRegWrite_w & ~stall_mem),
        .ra1(rs1_d),
        .ra2(rs2_d),
        .wa(rd_w),
        .wd(result_w_f),
        .rd1(frd1_d),
        .rd2(frd2_d)
    );

    // =====================================================
    // control + immediate
    // =====================================================
    wire        PCSrc_d;
    wire        MemWrite_d;
    wire        ALUSrc_d;
    wire        RegWrite_d;
    wire        Branch_d;
    wire        ResultSrc_d;
    wire [1:0]  ImmSrc_d;
    wire [2:0]  ALUControl_d;
    wire [2:0]  MemOp_d;

    wire        UseFPU_d;
    wire        FRegWrite_d;
    wire        ReadDataFromF_d;
    wire        WriteResultToF_d;
    wire        StoreDataFromF_d;
    wire        XResultFromFPU_d;
    wire [2:0]  FPUControl_d;

    wire [31:0] immext_d;

    control_unit_fl CU (
        .op(op_d),
        .funct3(funct3_d),
        .funct7(funct7_d),
        .rs2(rs2_d),
        .Zero(1'b0),

        .PCSrc(PCSrc_d),
        .ResultSrc(ResultSrc_d),
        .MemWrite(MemWrite_d),
        .ALUSrc(ALUSrc_d),
        .RegWrite(RegWrite_d),
        .Branch(Branch_d),
        .ImmSrc(ImmSrc_d),
        .ALUControl(ALUControl_d),
        .MemOp(MemOp_d),

        .UseFPU(UseFPU_d),
        .FRegWrite(FRegWrite_d),
        .ReadDataFromF(ReadDataFromF_d),
        .WriteResultToF(WriteResultToF_d),
        .StoreDataFromF(StoreDataFromF_d),
        .XResultFromFPU(XResultFromFPU_d),
        .FPUControl(FPUControl_d)
    );

    extend EXT (
        .Instr(ifid_instr),
        .ImmSrc(ImmSrc_d),
        .ImmExt(immext_d)
    );

    // =====================================================
    // ID/EX wires
    // =====================================================
    wire [31:0] pc_e;
    wire [31:0] rs1_data_e;
    wire [31:0] rs2_data_e;
    wire [31:0] frs1_data_e;
    wire [31:0] frs2_data_e;
    wire [31:0] imm_e;

    wire [4:0] rd_e;
    wire [4:0] rs1_e;
    wire [4:0] rs2_e;

    wire [2:0] funct3_e;
    wire [6:0] funct7_e;

    wire RegWrite_e;
    wire ResultSrc_e;
    wire MemWrite_e;
    wire ALUSrc_e;
    wire Branch_e;
    wire [2:0] ALUControl_e;
    wire [2:0] MemOp_e;

    wire UseFPU_e;
    wire FRegWrite_e;
    wire ReadDataFromF_e;
    wire WriteResultToF_e;
    wire StoreDataFromF_e;
    wire XResultFromFPU_e;
    wire [2:0] FPUControl_e;

    // =====================================================
    // ID/EX
    // =====================================================
    ID_EX_FX ID_EX_REG (
        .clk(clk),
        .rst(rst),
        .stall(stall_mem),
        .flush(flush_e),

        .pc_in(ifid_pc),
        .rs1_data_in(rd1_d),
        .rs2_data_in(rd2_d),
        .frs1_data_in(frd1_d),
        .frs2_data_in(frd2_d),
        .imm_in(immext_d),

        .rs1_in(rs1_d),
        .rs2_in(rs2_d),
        .rd_in(rd_d),

        .funct3_in(funct3_d),
        .funct7_in(funct7_d),

        .RegWrite_in(RegWrite_d),
        .ResultSrc_in(ResultSrc_d),
        .MemWrite_in(MemWrite_d),
        .ALUSrc_in(ALUSrc_d),
        .Branch_in(Branch_d),
        .ALUControl_in(ALUControl_d),
        .MemOp_in(MemOp_d),

        .UseFPU_in(UseFPU_d),
        .FRegWrite_in(FRegWrite_d),
        .ReadDataFromF_in(ReadDataFromF_d),
        .WriteResultToF_in(WriteResultToF_d),
        .StoreDataFromF_in(StoreDataFromF_d),
        .XResultFromFPU_in(XResultFromFPU_d),
        .FPUControl_in(FPUControl_d),

        .pc_out(pc_e),
        .rs1_data_out(rs1_data_e),
        .rs2_data_out(rs2_data_e),
        .frs1_data_out(frs1_data_e),
        .frs2_data_out(frs2_data_e),
        .imm_out(imm_e),

        .rs1_out(rs1_e),
        .rs2_out(rs2_e),
        .rd_out(rd_e),

        .funct3_out(funct3_e),
        .funct7_out(funct7_e),

        .RegWrite_out(RegWrite_e),
        .ResultSrc_out(ResultSrc_e),
        .MemWrite_out(MemWrite_e),
        .ALUSrc_out(ALUSrc_e),
        .Branch_out(Branch_e),
        .ALUControl_out(ALUControl_e),
        .MemOp_out(MemOp_e),

        .UseFPU_out(UseFPU_e),
        .FRegWrite_out(FRegWrite_e),
        .ReadDataFromF_out(ReadDataFromF_e),
        .WriteResultToF_out(WriteResultToF_e),
        .StoreDataFromF_out(StoreDataFromF_e),
        .XResultFromFPU_out(XResultFromFPU_e),
        .FPUControl_out(FPUControl_e)
    );

    // =====================================================
    // forwarding wires
    // =====================================================
    wire [31:0] alu_operand_a;
    wire [31:0] alu_operand_b;

    wire [31:0] fpu_operand_a;
    wire [31:0] fpu_operand_b;

    wire RegWrite_m;
    wire [4:0] rd_m;

    wire [31:0] alu_result_EXMEM;
    wire [31:0] fpu_result_EXMEM;

    wire [31:0] wb_data_common;

    forwarding_topo_RV32IF FWD_TOP (
        .RegWrite_EXMEM(RegWrite_m),
        .RegWrite_MEMWB(RegWrite_base_w),

        .rd_EXMEM(rd_m),
        .rd_MEMWB(rd_w),

        .rs1_IDEX(rs1_e),
        .rs2_IDEX(rs2_e),

        .frs1_IDEX(rs1_e),
        .frs2_IDEX(rs2_e),

        .regfile_rs1(rs1_data_e),
        .regfile_rs2(rs2_data_e),

        .alu_result_EXMEM(alu_result_EXMEM),
        .mem_result_MEMWB(wb_data_common),

        .regfile_frs1(frs1_data_e),
        .regfile_frs2(frs2_data_e),

        .fpu_result_EXMEM(fpu_result_EXMEM),

        .alu_operand_a(alu_operand_a),
        .alu_operand_b(alu_operand_b),

        .fpu_operand_a(fpu_operand_a),
        .fpu_operand_b(fpu_operand_b)
    );

    // =====================================================
    // EX
    // =====================================================
    wire [31:0] SrcB_e;
    wire [31:0] alu_result_e;
    wire Zero_e;

    assign SrcB_e = ALUSrc_e ? imm_e : alu_operand_b;

    alu ALU (
        .a(alu_operand_a),
        .b(SrcB_e),
        .alu_ctrl(ALUControl_e),
        .result(alu_result_e),
        .zero(Zero_e)
    );

    // =====================================================
    // branch
    // =====================================================
    wire [31:0] PCTarget_e;
    wire PCSrc_e;

    adder BRANCH_ADDER (
        .a(pc_e),
        .b(imm_e),
        .y(PCTarget_e)
    );

    assign PCSrc_e = Branch_e & Zero_e;
    assign pc_next = PCSrc_e ? PCTarget_e : pc_plus4;

    // branch flush
    assign flush_d = PCSrc_e;

    // =====================================================
    // FPU
    // =====================================================
    localparam FPU_ADD    = 3'b000;
    localparam FPU_MUL    = 3'b001;

    wire [31:0] fpu_srcA_e;
    wire [31:0] fpu_srcB_e;
    wire [31:0] fpu_result_e;

    assign fpu_srcA_e =
        ReadDataFromF_e ? fpu_operand_a : alu_operand_a;

    assign fpu_srcB_e =
        ((FPUControl_e == FPU_ADD) ||
         (FPUControl_e == FPU_MUL))
            ? fpu_operand_b
            : 32'b0;

    FPU FPU_UNIT (
        .A(fpu_srcA_e),
        .B(fpu_srcB_e),
        .sel({2'b00, FPUControl_e}),
        .Result(fpu_result_e)
    );

    // resultado final do EX
    wire [31:0] ex_result_e;

    assign ex_result_e =
        UseFPU_e ? fpu_result_e : alu_result_e;

    // store inteiro ou float
    wire [31:0] store_data_e;

    assign store_data_e =
        StoreDataFromF_e ? fpu_operand_b : alu_operand_b;

    // =====================================================
    // EX/MEM
    // =====================================================
    wire ResultSrc_m;
    wire MemWrite_m;
    wire [2:0] MemOp_m;

    wire FRegWrite_m;
    wire WriteResultToF_m;
    wire XResultFromFPU_m;

    wire [31:0] ex_result_m;
    wire [31:0] store_data_m;

    EX_MEM_CTRL EX_MEM_CTRL_REG (
        .clk(clk),
        .rst(rst),
        .stall(stall_mem),

        .RegWrite_e(RegWrite_e),
        .ResultSrc_e(ResultSrc_e),
        .MemWrite_e(MemWrite_e),
        .MemOp_e(MemOp_e),
        .rd_e(rd_e),

        .FRegWrite_e(FRegWrite_e),
        .WriteResultToF_e(WriteResultToF_e),
        .XResultFromFPU_e(XResultFromFPU_e),

        .RegWrite_m(RegWrite_m),
        .ResultSrc_m(ResultSrc_m),
        .MemWrite_m(MemWrite_m),
        .MemOp_m(MemOp_m),
        .rd_m(rd_m),

        .FRegWrite_m(FRegWrite_m),
        .WriteResultToF_m(WriteResultToF_m),
        .XResultFromFPU_m(XResultFromFPU_m),

        .alu_result_e(alu_result_e),
        .fpu_result_e(fpu_result_e),
        .store_data_e(store_data_e),

        .alu_result_EXMEM(alu_result_EXMEM),
        .fpu_result_EXMEM(fpu_result_EXMEM),
        .store_data_m(store_data_m),

        .ex_result_e(ex_result_e),
        .ex_result_m(ex_result_m)
    );

    // =====================================================
    // MEM + MMIO AXI-Lite Bridge & Slave IP
    // =====================================================
    wire        is_mmio    = ex_result_m[31];
    wire [31:0] dmem_rdata;
    wire [31:0] axi_rdata;
    wire [31:0] ReadData_m;

    data_memory_FPU DMEM (
        .clk(clk),
        .we(MemWrite_m & ~is_mmio & ~stall_mem),
        .memop(MemOp_m),
        .a(ex_result_m),
        .wd(store_data_e),
        .rd(dmem_rdata)
    );

    // Fios dos 5 canais AXI-Lite
    wire [31:0] axi_awaddr, axi_wdata, axi_araddr, axi_s_rdata;
    wire [3:0]  axi_wstrb;
    wire [1:0]  axi_bresp, axi_rresp;
    wire        axi_awvalid, axi_awready;
    wire        axi_wvalid, axi_wready;
    wire        axi_bvalid, axi_bready;
    wire        axi_arvalid, axi_arready;
    wire        axi_rvalid, axi_rready;

    mmio_axi_bridge MMIO_BRIDGE (
        .clk           (clk),
        .rst_n         (~rst),

        .mem_addr      (ex_result_m),
        .mem_wdata     (store_data_m),
        .mem_read      (ResultSrc_m),
        .mem_write     (MemWrite_m),
        .mem_rdata     (axi_rdata),
        .stall_mem     (stall_mem),

        .m_axi_awaddr  (axi_awaddr),
        .m_axi_awvalid (axi_awvalid),
        .m_axi_awready (axi_awready),

        .m_axi_wdata   (axi_wdata),
        .m_axi_wstrb   (axi_wstrb),
        .m_axi_wvalid  (axi_wvalid),
        .m_axi_wready  (axi_wready),

        .m_axi_bresp   (axi_bresp),
        .m_axi_bvalid  (axi_bvalid),
        .m_axi_bready  (axi_bready),

        .m_axi_araddr  (axi_araddr),
        .m_axi_arvalid (axi_arvalid),
        .m_axi_arready (axi_arready),

        .m_axi_rdata   (axi_s_rdata),
        .m_axi_rresp   (axi_rresp),
        .m_axi_rvalid  (axi_rvalid),
        .m_axi_rready  (axi_rready)
    );

    axi_lite_slave AXI_PERIPHERAL (
        .clk           (clk),
        .rst_n         (~rst),

        .s_axi_awaddr  (axi_awaddr),
        .s_axi_awvalid (axi_awvalid),
        .s_axi_awready (axi_awready),

        .s_axi_wdata   (axi_wdata),
        .s_axi_wstrb   (axi_wstrb),
        .s_axi_wvalid  (axi_wvalid),
        .s_axi_wready  (axi_wready),

        .s_axi_bresp   (axi_bresp),
        .s_axi_bvalid  (axi_bvalid),
        .s_axi_bready  (axi_bready),

        .s_axi_araddr  (axi_araddr),
        .s_axi_arvalid (axi_arvalid),
        .s_axi_arready (axi_arready),

        .s_axi_rdata   (axi_s_rdata),
        .s_axi_rresp   (axi_rresp),
        .s_axi_rvalid  (axi_rvalid),
        .s_axi_rready  (axi_rready)
    );

    assign ReadData_m = is_mmio ? axi_rdata : dmem_rdata;
    assign dado       = ReadData_m;

    // =====================================================
    // MEM/WB
    // =====================================================
    wire XResultFromFPU_w;

    MEM_WB MEM_WB_REG (
        .clk(clk),
        .rst(rst),
        .stall(stall_mem),

        .read_data_in(ReadData_m),
        .alu_result_in(ex_result_m),
        .rd_in(rd_m),

        .RegWrite_in(RegWrite_m),
        .ResultSrc_in(ResultSrc_m),

        .read_data_out(read_data_w),
        .alu_result_out(alu_result_w),
        .rd_out(rd_w),

        .RegWrite_out(RegWrite_base_w),
        .ResultSrc_out(ResultSrc_w),

        .XResultFromFPU_in(XResultFromFPU_m),
        .XResultFromFPU_out(XResultFromFPU_w)
    );

    // =====================================================
    // pipeline paralelo sinais F
    // =====================================================
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            FRegWrite_w_r <= 1'b0;
            WriteResultToF_w_r <= 1'b0;
        end
        else if (!stall_mem) begin
            FRegWrite_w_r <= FRegWrite_m;
            WriteResultToF_w_r <= WriteResultToF_m;
        end
    end

    // =====================================================
    // WB
    // =====================================================
    assign wb_data_common =
        ResultSrc_w ? read_data_w : alu_result_w;

    // banco X
    assign Result_w   = wb_data_common;
    assign RegWrite_w = RegWrite_base_w | XResultFromFPU_w;

    // banco F
    assign FRegWrite_w =
        FRegWrite_w_r & WriteResultToF_w_r;

    assign result_w_f = wb_data_common;

endmodule

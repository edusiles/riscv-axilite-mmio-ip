module forwarding_topo_RV32IF(
//Control
input RegWrite_EXMEM,
input RegWrite_MEMWB,
input [4:0] rd_EXMEM,
input [4:0] rd_MEMWB,
input [4:0] rs1_IDEX,
input [4:0] rs2_IDEX,
input [4:0] frs1_IDEX,
input [4:0] frs2_IDEX,

//MUX_X
input [31:0] regfile_rs1,
input [31:0] regfile_rs2,
input [31:0] alu_result_EXMEM,
input [31:0] mem_result_MEMWB,

//saídas_X
 output [31:0] alu_operand_a,
 output [31:0] alu_operand_b,

 //MUX_F
 input [31:0] regfile_frs1,
input [31:0] regfile_frs2,
input [31:0] fpu_result_EXMEM,

//saídas_F
 output [31:0] fpu_operand_a,
 output [31:0] fpu_operand_b
);

//Conexões internas
wire [1:0] operand_a_sel;
wire [1:0] operand_b_sel;
wire [1:0] fpu_operand_a_sel;
wire [1:0]fpu_operand_b_sel;

forwarding_control_RV32IF CONTROL(
    .RegWrite_EXMEM(RegWrite_EXMEM), .RegWrite_MEMWB(RegWrite_MEMWB),
    .rd_EXMEM(rd_EXMEM), .rd_MEMWB(rd_MEMWB), .rs1_IDEX(rs1_IDEX),
    .rs2_IDEX(rs2_IDEX), .operand_a_sel(operand_a_sel), .operand_b_sel(operand_b_sel), .frs1_IDEX(frs1_IDEX),
    .frs2_IDEX(frs2_IDEX), .fpu_operand_a_sel(fpu_operand_a_sel), .fpu_operand_b_sel(fpu_operand_b_sel)
);

forwarding_mux_X MUX_X (.regfile_rs1(regfile_rs1), .regfile_rs2(regfile_rs2),
    .alu_result_EXMEM(alu_result_EXMEM), .mem_result_MEMWB(mem_result_MEMWB),
    .operand_a_sel(operand_a_sel), .operand_b_sel(operand_b_sel), .alu_operand_a(alu_operand_a),
    .alu_operand_b(alu_operand_b)
    );

forwarding_mux_F MUX_F (.regfile_frs1(regfile_frs1), .regfile_frs2(regfile_frs2),
    .fpu_result_EXMEM(fpu_result_EXMEM), .mem_result_MEMWB(mem_result_MEMWB),
    .fpu_operand_a_sel(fpu_operand_a_sel), .fpu_operand_b_sel(fpu_operand_b_sel), .fpu_operand_a(fpu_operand_a),
    .fpu_operand_b(fpu_operand_b)
    );
    
endmodule
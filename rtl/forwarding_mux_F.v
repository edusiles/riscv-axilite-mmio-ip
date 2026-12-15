// ===================================================
// Módulo: Forwarding MUX
// Seleciona os operandos para a ALU usando forwarding
// ===================================================
module forwarding_mux_F (
// Entradas
input wire [31:0] regfile_frs1,//Valor do reg. file (rs1)
input wire [31:0] regfile_frs2,//Valor do reg. file (rs2)
input wire [31:0] fpu_result_EXMEM,//Resultado do EX/MEM
input wire [31:0] mem_result_MEMWB,//Resultado do MEM/WB
input wire [1:0] fpu_operand_a_sel, //Seletor para op.A
 input wire [1:0] fpu_operand_b_sel, //Seletor para op.B
 // Saídas
 output wire [31:0] fpu_operand_a, //Op.A final para ALU
 output wire [31:0] fpu_operand_b //Op.B final para ALU
 );
 //-----------------------------------------
 // Multiplexador para operando A
 // 00-> regfile, 01-> EX/MEM, 10-> MEM/WB
 //-----------------------------------------
assign fpu_operand_a = (fpu_operand_a_sel == 2'b00) ? regfile_frs1 : (fpu_operand_a_sel == 2'b01) ? fpu_result_EXMEM : mem_result_MEMWB;
//----------------------------------------
// Multiplexador para operando B
// 00-> regfile, 01-> EX/MEM, 10-> MEM/WB
//----------------------------------------
assign fpu_operand_b = (fpu_operand_b_sel == 2'b00) ? regfile_frs2: (fpu_operand_b_sel == 2'b01) ? fpu_result_EXMEM : mem_result_MEMWB;
endmodule
// ===================================================
// Módulo: Forwarding MUX
// Seleciona os operandos para a ALU usando forwarding
// ===================================================
module forwarding_mux_X (
// Entradas
input wire [31:0] regfile_rs1,//Valor do reg. file (rs1)
input wire [31:0] regfile_rs2,//Valor do reg. file (rs2)
input wire [31:0] alu_result_EXMEM,//Resultado do EX/MEM
input wire [31:0] mem_result_MEMWB,//Resultado do MEM/WB
input wire [1:0] operand_a_sel, //Seletor para op.A
 input wire [1:0] operand_b_sel, //Seletor para op.B
 // Saídas
 output wire [31:0] alu_operand_a, //Op.A final para ALU
 output wire [31:0] alu_operand_b //Op.B final para ALU
 );
 //-----------------------------------------
 // Multiplexador para operando A
 // 00-> regfile, 01-> EX/MEM, 10-> MEM/WB
 //-----------------------------------------
assign alu_operand_a = (operand_a_sel == 2'b00) ? regfile_rs1 : (operand_a_sel == 2'b01) ? alu_result_EXMEM : mem_result_MEMWB;
//----------------------------------------
// Multiplexador para operando B
// 00-> regfile, 01-> EX/MEM, 10-> MEM/WB
//----------------------------------------
assign alu_operand_b = (operand_b_sel == 2'b00) ? regfile_rs2: (operand_b_sel == 2'b01) ? alu_result_EXMEM : mem_result_MEMWB;
endmodule
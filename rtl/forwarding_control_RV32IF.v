//O Forwarding é uma unidade que monitora se a instrução atual precisa de um operando cujo resultado ainda não foi escrito no banco de registradores. Caso isso aconteça, ela encaminha diretamente o resultado produzido pelos estágios seguintes, evitando que a ALU utilize um valor desatualizado.

//Em uma arquitetura pipeline, uma instrução pode depender do resultado de outra que ainda não escreveu esse valor no banco de registradores. Como o resultado já foi calculado pela ALU ou pela FPU, a unidade de Forwarding detecta essa dependência e encaminha diretamente esse valor para a próxima execução, evitando que a ALU ou a FPU utilizem dados desatualizados e eliminando a necessidade de interromper o pipeline.

/// ======================================================
// Forwarding Unit para pipeline RISC -V
// Responsável por selecionar a origem dos operandos
// para evitar data hazards
// ======================================================

module forwarding_control_RV32IF (

    // Entradas: informações dos estágios do pipeline
    input wire RegWrite_EXMEM , // Hab. escrita no EX/MEM
    input wire RegWrite_MEMWB , // Hab. escrita no MEM/WB
    input wire [4:0] rd_EXMEM ,// Reg. destino no EX/MEM
    input wire [4:0] rd_MEMWB ,// Reg. destino no MEM/WB
    input wire [4:0] rs1_IDEX ,// Reg. fonte 1 no ID/EX
    input wire [4:0] rs2_IDEX ,// Reg. fonte 2 no ID/EX

    // Saídas: seletores de mux para operandos
    output reg [1:0] operand_a_sel ,// Seletor para op.A
    output reg [1:0] operand_b_sel, // Seletor para op.B

    //FPU
    input [4:0] frs1_IDEX,
    input [4:0] frs2_IDEX,
    output reg [1:0] fpu_operand_a_sel,
    output reg [1:0] fpu_operand_b_sel

);
// --------------------------------------------------
// Codificação dos seletores:
// 2'b00 -> Dado do register file (sem forwarding)
// 2'b01 -> Dado do estágio EX/MEM
// 2'b10 -> Dado do estágio MEM/WB
// --------------------------------------------------

always @(*) begin
// Valores padrão
operand_a_sel = 2'b00;
operand_b_sel = 2'b00;
fpu_operand_a_sel = 2'b00;
fpu_operand_b_sel = 2'b00;

// Forwarding para rs1 (operando A)
if (RegWrite_EXMEM && rd_EXMEM != 0 && rd_EXMEM == rs1_IDEX)
    operand_a_sel = 2'b01; // do EX/MEM
else if (RegWrite_MEMWB && rd_MEMWB != 0 && rd_MEMWB == rs1_IDEX)
    operand_a_sel = 2'b10; // do MEM/WB

    // Forwarding para rs2 (operando B)
    if (RegWrite_EXMEM && rd_EXMEM != 0 && rd_EXMEM == rs2_IDEX)
        operand_b_sel = 2'b01; // do EX/MEM
    else if (RegWrite_MEMWB && rd_MEMWB != 0 && rd_MEMWB == rs2_IDEX)
        operand_b_sel = 2'b10; // do MEM/WB

        // =========================
        // Forwarding para FPU (F)
        // =========================

        // frs1 -> operando A da FPU
        if (RegWrite_EXMEM && rd_EXMEM != 0 && rd_EXMEM == frs1_IDEX)
            fpu_operand_a_sel = 2'b01;
        else if (RegWrite_MEMWB && rd_MEMWB != 0 && rd_MEMWB == frs1_IDEX)
            fpu_operand_a_sel = 2'b10;

        // frs2 -> operando B da FPU
        if (RegWrite_EXMEM && rd_EXMEM != 0 && rd_EXMEM == frs2_IDEX)
            fpu_operand_b_sel = 2'b01;
        else if (RegWrite_MEMWB && rd_MEMWB != 0 && rd_MEMWB == frs2_IDEX)
            fpu_operand_b_sel = 2'b10;
    end

endmodule
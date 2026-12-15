/*
IF
↓
Busca a instrução

↓

IF_ID

↓

ID

↓

Descobre:
- quem são os operandos
- qual o imediato
- qual operação executar
- se usa ALU ou FPU
- se vai acessar memória
- se escreve registrador
...

↓

ID_EX

↓

leva tudo isso para o Execute
*/

module ID_EX_FX (
    input wire clk,
    input wire rst,
    input wire stall,
    input wire flush,

    // dados
    input wire [31:0] pc_in,
    input wire [31:0] rs1_data_in,
    input wire [31:0] rs2_data_in,
    input wire [31:0] frs1_data_in,
    input wire [31:0] frs2_data_in,
    input wire [31:0] imm_in,

    input wire [4:0] rs1_in,
    input wire [4:0] rs2_in,
    input wire [4:0] rd_in,

    input wire [2:0] funct3_in,
    input wire [6:0] funct7_in,

    // controle inteiro
    input wire RegWrite_in,
    input wire ResultSrc_in,
    input wire MemWrite_in,
    input wire ALUSrc_in,
    input wire Branch_in,
    input wire [2:0] ALUControl_in,
    input wire [2:0] MemOp_in,

    // controle F
    input wire UseFPU_in,
    input wire FRegWrite_in,
    input wire ReadDataFromF_in,
    input wire WriteResultToF_in,
    input wire StoreDataFromF_in,
    input wire XResultFromFPU_in,
    input wire [2:0] FPUControl_in,

    // saídas
    output reg [31:0] pc_out,
    output reg [31:0] rs1_data_out,
    output reg [31:0] rs2_data_out,
    output reg [31:0] frs1_data_out,
    output reg [31:0] frs2_data_out,
    output reg [31:0] imm_out,

    output reg [4:0] rs1_out,
    output reg [4:0] rs2_out,
    output reg [4:0] rd_out,

    output reg [2:0] funct3_out,
    output reg [6:0] funct7_out,

    output reg RegWrite_out,
    output reg ResultSrc_out,
    output reg MemWrite_out,
    output reg ALUSrc_out,
    output reg Branch_out,
    output reg [2:0] ALUControl_out,
    output reg [2:0] MemOp_out,

    output reg UseFPU_out,
    output reg FRegWrite_out,
    output reg ReadDataFromF_out,
    output reg WriteResultToF_out,
    output reg StoreDataFromF_out,
    output reg XResultFromFPU_out,
    output reg [2:0] FPUControl_out
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        pc_out <= 0;
        rs1_data_out <= 0;
        rs2_data_out <= 0;
        frs1_data_out <= 0;
        frs2_data_out <= 0;
        imm_out <= 0;

        rs1_out <= 0;
        rs2_out <= 0;
        rd_out <= 0;

        funct3_out <= 0;
        funct7_out <= 0;

        RegWrite_out <= 0;
        ResultSrc_out <= 0;
        MemWrite_out <= 0;
        ALUSrc_out <= 0;
        Branch_out <= 0;
        ALUControl_out <= 0;
        MemOp_out <= 0;

        UseFPU_out <= 0;
        FRegWrite_out <= 0;
        ReadDataFromF_out <= 0;
        WriteResultToF_out <= 0;
        StoreDataFromF_out <= 0;
        XResultFromFPU_out <= 0;
        FPUControl_out <= 0;
    end
    else if (!stall) begin
        if (flush) begin
            RegWrite_out <= 0;
            ResultSrc_out <= 0;
            MemWrite_out <= 0;
            ALUSrc_out <= 0;
            Branch_out <= 0;
            ALUControl_out <= 0;
            MemOp_out <= 0;

            UseFPU_out <= 0;
            FRegWrite_out <= 0;
            ReadDataFromF_out <= 0;
            WriteResultToF_out <= 0;
            StoreDataFromF_out <= 0;
            XResultFromFPU_out <= 0;
            FPUControl_out <= 0;
        end
        else begin
            pc_out <= pc_in;
            rs1_data_out <= rs1_data_in;
            rs2_data_out <= rs2_data_in;
            frs1_data_out <= frs1_data_in;
            frs2_data_out <= frs2_data_in;
            imm_out <= imm_in;

            rs1_out <= rs1_in;
            rs2_out <= rs2_in;
            rd_out <= rd_in;

            funct3_out <= funct3_in;
            funct7_out <= funct7_in;

            RegWrite_out <= RegWrite_in;
            ResultSrc_out <= ResultSrc_in;
            MemWrite_out <= MemWrite_in;
            ALUSrc_out <= ALUSrc_in;
            Branch_out <= Branch_in;
            ALUControl_out <= ALUControl_in;
            MemOp_out <= MemOp_in;

            UseFPU_out <= UseFPU_in;
            FRegWrite_out <= FRegWrite_in;
            ReadDataFromF_out <= ReadDataFromF_in;
            WriteResultToF_out <= WriteResultToF_in;
            StoreDataFromF_out <= StoreDataFromF_in;
            XResultFromFPU_out <= XResultFromFPU_in;
            FPUControl_out <= FPUControl_in;
        end
    end
end

endmodule

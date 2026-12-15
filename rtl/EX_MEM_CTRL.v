// ==========================================================
// Registrador EX/MEM adaptado ao topo_RV32IF_FPU
// Guarda controle + resultados necessários para forwarding
// ==========================================================

module EX_MEM_CTRL (
    input  wire       clk,
    input  wire       rst,
    input  wire       stall,

    // Entradas vindas do estágio EX
    input  wire       RegWrite_e,
    input  wire       ResultSrc_e,
    input  wire       MemWrite_e,
    input  wire [2:0] MemOp_e,
    input  wire [4:0] rd_e,

    // Resultados do EX
    input  wire [31:0] alu_result_e,
    input  wire [31:0] fpu_result_e,
    input  wire [31:0] store_data_e,

    // Sinais da extensão F
    input  wire       FRegWrite_e,
    input  wire       WriteResultToF_e,
    input  wire       XResultFromFPU_e,

    // Saídas registradas para MEM / forwarding
    output reg        RegWrite_m,
    output reg        ResultSrc_m,
    output reg        MemWrite_m,
    output reg [2:0]  MemOp_m,
    output reg [4:0]  rd_m,

    output reg [31:0] alu_result_EXMEM,
    output reg [31:0] fpu_result_EXMEM,
    output reg [31:0] store_data_m,

    // Saídas registradas da extensão F
    output reg        FRegWrite_m,
    output reg        WriteResultToF_m,
    output reg        XResultFromFPU_m,

    input  wire [31:0] ex_result_e,
    output reg  [31:0] ex_result_m
);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            RegWrite_m        <= 1'b0;
            ResultSrc_m       <= 1'b0;
            MemWrite_m        <= 1'b0;
            MemOp_m           <= 3'b000;
            rd_m              <= 5'b00000;

            alu_result_EXMEM  <= 32'b0;
            fpu_result_EXMEM  <= 32'b0;
            store_data_m      <= 32'b0;

            FRegWrite_m       <= 1'b0;
            WriteResultToF_m  <= 1'b0;
            XResultFromFPU_m  <= 1'b0;
            ex_result_m       <= 32'b0;
        end
        else if (!stall) begin
            RegWrite_m        <= RegWrite_e;
            ResultSrc_m       <= ResultSrc_e;
            MemWrite_m        <= MemWrite_e;
            MemOp_m           <= MemOp_e;
            rd_m              <= rd_e;

            alu_result_EXMEM  <= alu_result_e;
            fpu_result_EXMEM  <= fpu_result_e;
            store_data_m      <= store_data_e;

            FRegWrite_m       <= FRegWrite_e;
            WriteResultToF_m  <= WriteResultToF_e;
            XResultFromFPU_m  <= XResultFromFPU_e;
            ex_result_m       <= ex_result_e;
        end
    end

endmodule

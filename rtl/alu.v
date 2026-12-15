// faz a conta e escreve o retorno nos registradores. Calculadora de acordo com a operação que chega para ela fazer

module alu (
    input  wire signed [31:0] a,         // TOPO: SrcA (geralmente RD1)
    input  wire signed [31:0] b,         // TOPO: SrcB (RD2 ou ImmExt via ALUSrc)
    input  wire signed [2:0]  alu_ctrl,  // TOPO: ALUControl
    output reg  signed [31:0] result,    // TOPO: ALUResult
    output reg  signed zero       // TOPO: Zero (para branch)
);
    reg [31:0] ResultReg;

always @(*) begin
    case (alu_ctrl)
        3'b000: result = a + b;
        3'b001: result = a - b;
        3'b010: result = a & b;
        3'b011: result = a | b;
        3'b101: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
        default: result = 32'b0;
    endcase

    if (result == 0)
        zero = 1'b1;
    else
        zero = 1'b0;
end
endmodule 
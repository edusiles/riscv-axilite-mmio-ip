//O adder é utilizado para calcular o endereço da próxima instrução sequencial, realizando a operação Y = PC + b que é sempre 4. Ou seja, cresce de 4 em 4 as instruções porque cada instrução tem 32 bits

module adder (
    input  wire [31:0] a,   // TOPO: PC
    input  wire [31:0] b,   // TOPO: 32'd4  (PCPlus4) ou ImmExt (PCTarget)
    output wire [31:0] y    // TOPO: PCPlus4 ou PCTarget
);
    assign y = a + b;
endmodule
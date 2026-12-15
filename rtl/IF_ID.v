//estágio intermediário entre IF e ID no qual acaba o estágio 1 e armazena temporariamente a instrução que foi buscada na memória para que não seja sobrescrito no estágio 2 quando buscar a nova instrução e o pc correspondente.

//A latência da arquitetura é de cinco ciclos, pois cada instrução precisa atravessar os cinco estágios do pipeline. Entretanto, após o enchimento do pipeline, uma nova instrução pode ser concluída a cada ciclo de clock, aumentando significativamente o throughput quando comparado à arquitetura single-cycle.

module IF_ID (
    input wire clk,
    input wire rst,
    input wire stall,
    input wire flush,

    input wire [31:0] pc_in,
    input wire [31:0] instr_in,

    output reg [31:0] pc_out,
    output reg [31:0] instr_out
);

    always @(posedge clk or posedge rst or posedge flush) begin
              if (rst) begin
            pc_out    <= 32'b0;
            instr_out <= 32'b0;
        end
        else if (flush) begin
            pc_out    <= 32'b0;
            instr_out <= 32'b0;
        end
        else if (!stall) begin
            pc_out    <= pc_in;
            instr_out <= instr_in;
        end
    end

endmodule
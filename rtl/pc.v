//O PC é responsável por armazenar o endereço da instrução atual que será executada. A cada ciclo de clock, quando habilitado, ele recebe o próximo endereço calculado pela arquitetura através do sinal pc_next. Em caso de reset, o PC retorna para o endereço inicial da memória de instruções (0x00000000). O valor armazenado no PC é utilizado pela memória de instruções para buscar a próxima instrução a ser executada.

module pc (
    input  wire        clk,
    input  wire        rst,
    input  wire        enable,
    input  wire [31:0] pc_next,
    output reg  [31:0] pc
);

    localparam [31:0] PC_RESET = 32'h0000_0000;

    always @(posedge clk or posedge rst) begin
        if (rst)
            pc <= PC_RESET;
        else if (enable)
            pc <= pc_next;
    end

endmodule
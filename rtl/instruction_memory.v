//0x00000000 -> addi ; 0x00000004 -> add ; 0x00000008 -> lw ; 0x0000000C -> sw

//A memória de instruções é responsável por armazenar o programa executado pelo processador. Antes da execução, ela opera em modo de carregamento (we = 0), permitindo que instruções sejam escritas em endereços específicos através dos sinais ADDR_INST, Instrucoes, clk_load e we. Após o carregamento do programa, a memória passa para o modo de execução, utilizando o endereço fornecido pelo PC para retornar a instrução indicada para entrar no IF.


module instruction_memory #(
    parameter DEPTH = 1024
)(
    input  wire        clk_load,       // clock para carregamento via UVM/testbench
    input  wire        we,             // habilita escrita
    input  wire [31:0] pc,             // endereço normal do processador
    input  wire [31:0] ADDR_INST,      // endereço externo para carga
    input  wire [31:0] Instrucoes,     // instrução a ser carregada
    output wire [31:0] rd              // instrução lida
);

    reg [31:0] mem [0:DEPTH-1];

    wire [31:0] selected_addr;
    wire [31:0] word_addr;

    // quando we=1, usa endereço externo
    // quando we=0, usa PC normal
    assign selected_addr = we ? ADDR_INST : pc;

    // alinhamento por palavra
    assign word_addr = selected_addr[31:2];

    // leitura assíncrona
    assign rd = mem[word_addr];

    // escrita síncrona
    always @(posedge clk_load) begin
        if (we) begin
            mem[word_addr] <= Instrucoes;
        end
    end

endmodule
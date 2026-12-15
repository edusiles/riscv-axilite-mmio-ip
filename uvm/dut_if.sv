interface dut_if(input logic clk);
    logic        rst;          // controlado pelo driver
    logic        clk_load;     // clock para carregamento de instruções na memória
    logic        we;           // (1) habilita a escrita de instruções na memória de programa | (0) roda programa
    logic [31:0] ADDR_INST;    // barramento de endereços para carregamento de instruções
    logic [31:0] Instrucoes;   // barramento de carregamento de instruções na memória

    logic [31:0] Dado;         // dado de saida da memória RAM

    // sondas apenas leitura dos bancos de registradores para a verificacao em simulacao
    logic [31:0] x_regs[0:31];  // espelho de Register File X
    logic [31:0] f_regs[0:31];  // espelho de Register File F
    logic [31:0] ifid_instr_probe; // saber o tipo de instrução (pegar o opcode e funct7)
endinterface

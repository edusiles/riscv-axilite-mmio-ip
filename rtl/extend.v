//O módulo Extend é responsável por extrair o campo imediato presente na instrução RISC-V e convertê-lo para um valor de 32 bits. Dependendo do formato da instrução (I, S ou B), o imediato pode estar localizado em diferentes posições dentro da instrução, sendo necessário reconstruí-lo antes de enviá-lo para os estágios seguintes do pipeline. Esse valor será utilizado principalmente pela ALU em operações como addi, cálculos de endereços para lw e sw e cálculo do endereço de destino em instruções de desvio.

//basicamente sei lá, recebo um 5 de imediato em uma instrução tipo x1 , x0 , 5. logo esse 5 seria um 000000000101.. 12 zeros por exemplo. Só que usamos 32 bits, então ele faz essa extensão seja com os bits dependendo da instrução que for, ou seja, extrai apenas o imediato e transforma em algo legível para o resto do sistema, reconstruindo o valor antes de enviar para a alu.

module extend (
    input  wire [31:0] Instr,
    input  wire [1:0]  ImmSrc,
    output reg  [31:0] ImmExt
);

always @(*) begin
    case (ImmSrc)

        // I-type (lw, addi, etc)
        2'b00: ImmExt = {{20{Instr[31]}}, Instr[31:20]};

        // S-type (sw)
        2'b01: ImmExt = {{20{Instr[31]}}, Instr[31:25], Instr[11:7]};

        // 🔥 B-type (branch) — CORRIGIDO
        2'b10: ImmExt = {{19{Instr[31]}},  // 🔥 19 e não 20
                         Instr[31],
                         Instr[7],
                         Instr[30:25],
                         Instr[11:8],
                         1'b0};

        default: ImmExt = 32'b0;
    endcase
end

endmodule
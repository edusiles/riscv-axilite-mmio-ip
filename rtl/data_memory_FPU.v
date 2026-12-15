module data_memory_FPU(
    input  wire        clk,
    input  wire        we,
    input  wire [2:0]  memop,
    input  wire [31:0] a,     // endereço em bytes
    input  wire [31:0] wd,    // dado de escrita
    output reg  [31:0] rd     // dado de leitura
);

    reg [31:0] ram [0:1023];
    integer i;

    wire [9:0] addr_word;
    reg  [31:0] word_data;

    reg  [7:0]  byte_data;
    reg  [15:0] half_data;

    assign addr_word = a[11:2];

    // =========================
    // INICIALIZAÇÃO
    // =========================
    initial begin
        for (i = 0; i < 1024; i = i + 1)
            ram[i] = 32'h00000000;

        ram[0] = 32'h12345678;
        ram[1] = 32'h89ABCDEF;
        ram[2] = 32'h00000000;
        ram[3] = 32'hFFFFFFFF;
    end

    // =========================
    // LEITURA (TORNADA MAIS SEGURA)
    // =========================
    always @(*) begin
        word_data = ram[addr_word];

        // byte
        case (a[1:0])
            2'b00: byte_data = word_data[7:0];
            2'b01: byte_data = word_data[15:8];
            2'b10: byte_data = word_data[23:16];
            2'b11: byte_data = word_data[31:24];
        endcase

        // half
        case (a[1])
            1'b0: half_data = word_data[15:0];
            1'b1: half_data = word_data[31:16];
        endcase

        case (memop)
            3'b000: rd = word_data;                          // LW
            3'b001: rd = {{24{byte_data[7]}}, byte_data};    // LB
            3'b010: rd = {{16{half_data[15]}}, half_data};   // LH
            3'b011: rd = {24'b0, byte_data};                 // LBU
            3'b100: rd = {16'b0, half_data};                 // LHU
            default: rd = word_data;
        endcase
    end

    // =========================
    // ESCRITA (CORRIGIDA)
    // =========================
    always @(posedge clk) begin
        if (we) begin
            case (memop)

                // SW
                3'b000: ram[addr_word] <= wd;

                // SB
                3'b001: begin
                    case (a[1:0])
                        2'b00: ram[addr_word][7:0]   <= wd[7:0];
                        2'b01: ram[addr_word][15:8]  <= wd[7:0];
                        2'b10: ram[addr_word][23:16] <= wd[7:0];
                        2'b11: ram[addr_word][31:24] <= wd[7:0];
                    endcase
                end

                // SH
                3'b010: begin
                    case (a[1])
                        1'b0: ram[addr_word][15:0]  <= wd[15:0];
                        1'b1: ram[addr_word][31:16] <= wd[15:0];
                    endcase
                end

                default: ram[addr_word] <= ram[addr_word];
            endcase
        end
    end

endmodule
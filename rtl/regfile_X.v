module regfile_X (
    input wire clk,
    input wire rst,
    input wire we3,
    input wire [4:0] ra1,
    input wire [4:0] ra2,
    input wire [4:0] wa3,
    input wire [31:0] wd3,
    output wire [31:0] rd1,
    output wire [31:0] rd2
);

    reg [31:0] registers [31:0];
    integer i;

    // escrita em borda oposta
    always @(negedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < 32; i = i + 1) begin
                registers[i] <= 32'b0;
            end
        end
        else if (we3 && wa3 != 5'd0) begin
            registers[wa3] <= wd3;
        end
    end

    // leitura assíncrona
    assign rd1 = (ra1 == 5'd0) ? 32'b0 : registers[ra1];
    assign rd2 = (ra2 == 5'd0) ? 32'b0 : registers[ra2];

endmodule
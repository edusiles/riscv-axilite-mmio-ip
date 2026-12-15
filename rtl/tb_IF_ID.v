module tb_IF_ID;

    reg clk;
    reg rst;
    reg stall;
    reg flush;

    reg  [31:0] pc_in;
    reg  [31:0] instr_in;

    wire [31:0] pc_out;
    wire [31:0] instr_out;

    // DUT
    IF_ID dut (
        .clk(clk),
        .rst(rst),
        .stall(stall),
        .flush(flush),
        .pc_in(pc_in),
        .instr_in(instr_in),
        .pc_out(pc_out),
        .instr_out(instr_out)
    );

    // clock 100MHz
    always #5 clk = ~clk;

    initial begin
        $dumpfile("if_id.vcd");
        $dumpvars(0, tb_IF_ID);

        // init
        clk = 0;
        rst = 1;
        stall = 0;
        flush = 0;
        pc_in = 0;
        instr_in = 0;

        // reset
        #12;
        rst = 0;

        // =========================
        // 1. escrita normal
        // =========================
        #10;
        pc_in = 32'h1000;
        instr_in = 32'hAAAA_BBBB;

        #10;
        pc_in = 32'h1004;
        instr_in = 32'hCCCC_DDDD;

        // =========================
        // 2. stall (deve manter valor)
        // =========================
        stall = 1;
        pc_in = 32'h2000;
        instr_in = 32'h1111_2222;

        #20;
        stall = 0;

        // =========================
        // 3. flush (zera registradores)
        // =========================
        pc_in = 32'h3000;
        instr_in = 32'hDEAD_BEEF;

        #10;
        flush = 1;

        #10;
        flush = 0;

        // =========================
        // 4. volta operação normal
        // =========================
        pc_in = 32'h4000;
        instr_in = 32'h1234_5678;

        #20;

        $finish;
    end

endmodule
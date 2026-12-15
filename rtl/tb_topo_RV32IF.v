module tb_topo_RV32IF;

    reg clk;
    reg rst;

    reg clk_load;
    reg we;
    reg [31:0] ADDR_INST;
    reg [31:0] Instrucoes;
    wire [31:0] dado ;

    topo_RV32IF_FPU dut (
        .clk(clk),
        .rst(rst),
        .clk_load(clk_load),
        .we(we),
        .ADDR_INST(ADDR_INST),
        .Instrucoes(Instrucoes),
        .dado(dado)
    );

    // =========================
    // clock principal CPU
    // =========================
    always #5 clk = ~clk;

    // =========================
    // task para carregar instrução
    // =========================
    task load_instr;
        input [31:0] addr;
        input [31:0] instr;
        begin
            ADDR_INST  = addr;
            Instrucoes = instr;

            #2;
            clk_load = 1;
            #2;
            clk_load = 0;
            #2;
        end
    endtask

    initial begin
        clk = 0;
        rst = 1;

        clk_load = 0;
        we = 1;

        ADDR_INST = 0;
        Instrucoes = 0;

        // =========================
        // carregar programa
        // =========================

        // EXEMPLO:
        // addi x1, x0, 5
        load_instr(32'h00000000, 32'h00500093);

        // addi x2, x0, 10
        load_instr(32'h00000004, 32'h00A00113);

        // add x3, x1, x2
        load_instr(32'h00000008, 32'h002081B3);

        // sw x3, 0(x0)
        load_instr(32'h0000000C, 32'h00302023);

        // lw x4, 0(x0)
        load_instr(32'h00000010, 32'h00002203);

        // nop
        load_instr(32'h00000014, 32'h00000013);

        // =========================
        // fim do carregamento
        // =========================
        we = 0;

        #10;
        rst = 0;

        // roda CPU
        #100;

        $finish;
    end

    // =========================
    // monitor
    // =========================
    always @(posedge clk) begin
        if (!rst) begin
            $display(
                "PC=%h | Instr=%h | RegWrite=%b | rd=%d | Result=%h",
                dut.pc,
                dut.instr_if,
                dut.RegWrite_w,
                dut.rd_w,
                dut.Result_w
            );

            $display(
                "MEM_ADDR=%h | MEM_RD=%h",
                dut.ex_result_m,
                dut.ReadData_m
            );
        end
    end

endmodule
interface dut_if(input logic clk);
    logic        rst;          // controlado pelo driver
    logic        clk_load;     // clock para carregamento de instruções na memória
    logic        we;           // (1) habilita a escrita de instruções | (0) roda programa
    logic [31:0] ADDR_INST;    // barramento de endereços para carregamento de instruções
    logic [31:0] Instrucoes;   // barramento de carregamento de instruções na memória

    logic [31:0] Dado;         // dado de saida do estágio MEM

    // Sondas dos bancos de registradores
    logic [31:0] x_regs[0:31];
    logic [31:0] f_regs[0:31];
    logic [31:0] ifid_instr_probe;

    // =========================================================================
    // Sondas dos 5 Canais AXI-Lite + Stall (MMIO Bridge <-> Slave)
    // =========================================================================
    logic        stall_mem;
    logic [31:0] axi_awaddr;
    logic        axi_awvalid;
    logic        axi_awready;
    logic [31:0] axi_wdata;
    logic        axi_wvalid;
    logic        axi_wready;
    logic [1:0]  axi_bresp;
    logic        axi_bvalid;
    logic        axi_bready;
    logic [31:0] axi_araddr;
    logic        axi_arvalid;
    logic        axi_arready;
    logic [31:0] axi_rdata;
    logic        axi_rvalid;
    logic        axi_rready;

    // =========================================================================
    // SystemVerilog Assertions (SVA) - Conformidade com Protocolo AXI-Lite
    // =========================================================================
    // Regra 1: AWVALID deve permanecer alto até AWREADY ser aceito
    property p_awvalid_stable;
        @(posedge clk) disable iff (rst)
        (axi_awvalid && !axi_awready) |=> axi_awvalid;
    endproperty
    assert_awvalid_stable: assert property (p_awvalid_stable)
        else $error("[SVA_AXI_FAIL] AWVALID caiu antes de AWREADY!");

    // Regra 2: WVALID deve permanecer alto até WREADY ser aceito
    property p_wvalid_stable;
        @(posedge clk) disable iff (rst)
        (axi_wvalid && !axi_wready) |=> axi_wvalid;
    endproperty
    assert_wvalid_stable: assert property (p_wvalid_stable)
        else $error("[SVA_AXI_FAIL] WVALID caiu antes de WREADY!");

    // Regra 3: ARVALID deve permanecer alto até ARREADY ser aceito
    property p_arvalid_stable;
        @(posedge clk) disable iff (rst)
        (axi_arvalid && !axi_arready) |=> axi_arvalid;
    endproperty
    assert_arvalid_stable: assert property (p_arvalid_stable)
        else $error("[SVA_AXI_FAIL] ARVALID caiu antes de ARREADY!");

    // Regra 4: Respostas BRESP e RRESP devem ser OKAY (2'b00) no handshake
    property p_bresp_okay;
        @(posedge clk) disable iff (rst)
        (axi_bvalid && axi_bready) |-> (axi_bresp == 2'b00);
    endproperty
    assert_bresp_okay: assert property (p_bresp_okay)
        else $error("[SVA_AXI_FAIL] BRESP diferente de OKAY!");

    // Cover properties para contabilizar cobertura de protocolo no Xcelium
    cov_axi_write: cover property (@(posedge clk) disable iff (rst) (axi_bvalid && axi_bready));
    cov_axi_read:  cover property (@(posedge clk) disable iff (rst) (axi_rvalid && axi_rready));

endinterface

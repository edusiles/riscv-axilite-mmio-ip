module axi_lite_slave (
    input  logic        clk,
    input  logic        rst_n,

    // Canal 1: Write Address (AW)
    input  logic [31:0] s_axi_awaddr,
    input  logic        s_axi_awvalid,
    output logic        s_axi_awready,

    // Canal 2: Write Data (W)
    input  logic [31:0] s_axi_wdata,
    input  logic [3:0]  s_axi_wstrb,
    input  logic        s_axi_wvalid,
    output logic        s_axi_wready,

    // Canal 3: Write Response (B)
    output logic [1:0]  s_axi_bresp,
    output logic        s_axi_bvalid,
    input  logic        s_axi_bready,

    // Canal 4: Read Address (AR)
    input  logic [31:0] s_axi_araddr,
    input  logic        s_axi_arvalid,
    output logic        s_axi_arready,

    // Canal 5: Read Data (R)
    output logic [31:0] s_axi_rdata,
    output logic [1:0]  s_axi_rresp,
    output logic        s_axi_rvalid,
    input  logic        s_axi_rready
);

    // Banco de 4 registradores periféricos
    logic [31:0] reg0; // 0x8000_0000 - Dados R/W
    logic [31:0] reg1; // 0x8000_0004 - Dados R/W
    logic [31:0] reg2; // 0x8000_0008 - Controle (bit 0 = enable timer)
    logic [31:0] reg3; // 0x8000_000C - Contador/Timer (Read-Only)

    // Latches internos de endereço e dado para escrita
    logic [31:0] awaddr_reg;
    logic [31:0] wdata_reg;
    logic        aw_captured;
    logic        w_captured;

    // Respostas fixas em OKAY (2'b00)
    assign s_axi_bresp = 2'b00;
    assign s_axi_rresp = 2'b00;

    // Lógica de Escrita (Canais AW, W e B)
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s_axi_awready <= 1'b0;
            s_axi_wready  <= 1'b0;
            s_axi_bvalid  <= 1'b0;
            aw_captured   <= 1'b0;
            w_captured    <= 1'b0;
            awaddr_reg    <= 32'd0;
            wdata_reg     <= 32'd0;
            reg0          <= 32'd0;
            reg1          <= 32'd0;
            reg2          <= 32'd0;
            reg3          <= 32'd0;
        end else begin
            // Timer interno incrementa se reg2[0] estiver ativo
            if (reg2[0]) begin
                reg3 <= reg3 + 32'd1;
            end

            // Aceita AW
            if (!s_axi_awready && s_axi_awvalid && !aw_captured && !s_axi_bvalid) begin
                s_axi_awready <= 1'b1;
                awaddr_reg    <= s_axi_awaddr;
                aw_captured   <= 1'b1;
            end else begin
                s_axi_awready <= 1'b0;
            end

            // Aceita W
            if (!s_axi_wready && s_axi_wvalid && !w_captured && !s_axi_bvalid) begin
                s_axi_wready <= 1'b1;
                wdata_reg    <= s_axi_wdata;
                w_captured   <= 1'b1;
            end else begin
                s_axi_wready <= 1'b0;
            end

            // Efetiva a escrita nos registradores quando ambos AW e W foram capturados
            if (aw_captured && w_captured && !s_axi_bvalid) begin
                case (awaddr_reg[3:2])
                    2'b00: reg0 <= wdata_reg;
                    2'b01: reg1 <= wdata_reg;
                    2'b10: reg2 <= wdata_reg;
                    2'b11: ; // reg3 é somente leitura (contador)
                endcase
                s_axi_bvalid <= 1'b1;
                aw_captured  <= 1'b0;
                w_captured   <= 1'b0;
            end else if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end
        end
    end

    // Lógica de Leitura (Canais AR e R)
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            s_axi_arready <= 1'b0;
            s_axi_rvalid  <= 1'b0;
            s_axi_rdata   <= 32'd0;
        end else begin
            if (!s_axi_arready && s_axi_arvalid && !s_axi_rvalid) begin
                s_axi_arready <= 1'b1;
                s_axi_rvalid  <= 1'b1;
                case (s_axi_araddr[3:2])
                    2'b00: s_axi_rdata <= reg0;
                    2'b01: s_axi_rdata <= reg1;
                    2'b10: s_axi_rdata <= reg2;
                    2'b11: s_axi_rdata <= reg3;
                endcase
            end else begin
                s_axi_arready <= 1'b0;
                if (s_axi_rvalid && s_axi_rready) begin
                    s_axi_rvalid <= 1'b0;
                end
            end
        end
    end

endmodule

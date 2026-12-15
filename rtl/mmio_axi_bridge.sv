module mmio_axi_bridge (
    input  logic        clk,
    input  logic        rst_n,

    // Interface com o Estágio MEM do RISC-V
    input  logic [31:0] mem_addr,
    input  logic [31:0] mem_wdata,
    input  logic        mem_read,
    input  logic        mem_write,
    output logic [31:0] mem_rdata,
    output logic        stall_mem,

    // Canal 1: AXI-Lite Write Address (AW)
    output logic [31:0] m_axi_awaddr,
    output logic        m_axi_awvalid,
    input  logic        m_axi_awready,

    // Canal 2: AXI-Lite Write Data (W)
    output logic [31:0] m_axi_wdata,
    output logic [3:0]  m_axi_wstrb,
    output logic        m_axi_wvalid,
    input  logic        m_axi_wready,

    // Canal 3: AXI-Lite Write Response (B)
    input  logic [1:0]  m_axi_bresp,
    input  logic        m_axi_bvalid,
    output logic        m_axi_bready,

    // Canal 4: AXI-Lite Read Address (AR)
    output logic [31:0] m_axi_araddr,
    output logic        m_axi_arvalid,
    input  logic        m_axi_arready,

    // Canal 5: AXI-Lite Read Data (R)
    input  logic [31:0] m_axi_rdata,
    input  logic [1:0]  m_axi_rresp,
    input  logic        m_axi_rvalid,
    output logic        m_axi_rready
);

    typedef enum logic [2:0] {
        IDLE        = 3'd0,
        WRITE_HAND  = 3'd1,
        WRITE_RESP  = 3'd2,
        READ_ADDR   = 3'd3,
        READ_DATA   = 3'd4,
        DONE        = 3'd5
    } state_t;

    state_t state, next_state;

    // Flags para rastrear handshakes independentes de AW e W
    logic aw_done, w_done;

    // Decodificação MMIO: MSB (bit 31) == 1 indica endereço periférico (>= 0x8000_0000)
    wire is_mmio_req = mem_addr[31] && (mem_read || mem_write);

    // Registrador de estado e captura de dados/flags
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= IDLE;
            aw_done   <= 1'b0;
            w_done    <= 1'b0;
            mem_rdata <= 32'd0;
        end else begin
            state <= next_state;

            // Controle das flags de handshake de escrita
            if (state == IDLE) begin
                aw_done <= 1'b0;
                w_done  <= 1'b0;
            end else if (state == WRITE_HAND) begin
                if (m_axi_awvalid && m_axi_awready) aw_done <= 1'b1;
                if (m_axi_wvalid  && m_axi_wready)  w_done  <= 1'b1;
            end

            // Captura do dado lido no handshake do canal R
            if (state == READ_DATA && m_axi_rvalid && m_axi_rready) begin
                mem_rdata <= m_axi_rdata;
            end
        end
    end

    // Lógica de transição de estados
    always_comb begin
        next_state = state;
        case (state)
            IDLE: begin
                if (is_mmio_req) begin
                    if (mem_write)     next_state = WRITE_HAND;
                    else if (mem_read) next_state = READ_ADDR;
                end
            end

            WRITE_HAND: begin
                // Avança quando ambos AW e W concluírem o handshake (no mesmo ciclo ou em ciclos distintos)
                if ((aw_done || (m_axi_awvalid && m_axi_awready)) &&
                    (w_done  || (m_axi_wvalid  && m_axi_wready))) begin
                    next_state = WRITE_RESP;
                end
            end

            WRITE_RESP: begin
                if (m_axi_bvalid && m_axi_bready) begin
                    next_state = DONE;
                end
            end

            READ_ADDR: begin
                if (m_axi_arvalid && m_axi_arready) begin
                    next_state = READ_DATA;
                end
            end

            READ_DATA: begin
                if (m_axi_rvalid && m_axi_rready) begin
                    next_state = DONE;
                end
            end

            DONE: begin
                // Libera o pipeline por 1 ciclo para a instrução avançar para WB
                next_state = IDLE;
            end

            default: next_state = IDLE;
        endcase
    end

    // Saídas combinacionais (sem latches)
    always_comb begin
        // Valores padrão
        m_axi_awaddr  = mem_addr;
        m_axi_awvalid = 1'b0;
        m_axi_wdata   = mem_wdata;
        m_axi_wstrb   = 4'b1111;
        m_axi_wvalid  = 1'b0;
        m_axi_bready  = 1'b0;
        m_axi_araddr  = mem_addr;
        m_axi_arvalid = 1'b0;
        m_axi_rready  = 1'b0;

        // Congela o pipeline imediatamente quando surge requisição MMIO até chegar em DONE
        stall_mem = (state == IDLE) ? is_mmio_req : (state != DONE);

        case (state)
            WRITE_HAND: begin
                m_axi_awvalid = !aw_done;
                m_axi_wvalid  = !w_done;
            end

            WRITE_RESP: begin
                m_axi_bready = 1'b1;
            end

            READ_ADDR: begin
                m_axi_arvalid = 1'b1;
            end

            READ_DATA: begin
                m_axi_rready = 1'b1;
            end

            default: ;
        endcase
    end

endmodule

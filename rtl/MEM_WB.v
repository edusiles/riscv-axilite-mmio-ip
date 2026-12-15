module MEM_WB (
    input  wire        clk,
    input  wire        rst,
    input  wire        stall,

    input  wire [31:0] read_data_in,
    input  wire [31:0] alu_result_in,
    input  wire [4:0]  rd_in,

    input  wire        RegWrite_in,
    input  wire        ResultSrc_in,

    input  wire        XResultFromFPU_in,

    output reg [31:0] read_data_out,
    output reg [31:0] alu_result_out,
    output reg [4:0]  rd_out,

    output reg        RegWrite_out,
    output reg        ResultSrc_out,

    output reg        XResultFromFPU_out
);

always @(posedge clk or posedge rst) begin
    if (rst) begin
        read_data_out <= 0;
        alu_result_out <= 0;
        rd_out <= 0;
        RegWrite_out <= 0;
        ResultSrc_out <= 0;
        XResultFromFPU_out <= 0;
    end
    else if (!stall) begin
        read_data_out <= read_data_in;
        alu_result_out <= alu_result_in;
        rd_out <= rd_in;
        RegWrite_out <= RegWrite_in;
        ResultSrc_out <= ResultSrc_in;
        XResultFromFPU_out <= XResultFromFPU_in;
    end
end

endmodule
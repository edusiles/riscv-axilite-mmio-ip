//A instrução armazenada no IF_ID chega ao estágio ID.

//Nesse momento ela é enviada simultaneamente para:

//- Register File X/F → descobrir o conteúdo dos registradores utilizados pela instrução;

//- Extend → extrair e estender o imediato para 32 bits;

//- Control Unit → identificar qual instrução está sendo executada e gerar todos os sinais de controle que serão utilizados pelo restante do pipeline.

module control_unit_fl(
    input  wire [6:0] op,
    input  wire [2:0] funct3,
    input  wire [6:0] funct7,
    input  wire [4:0] rs2,
    input  wire       Zero,

    output wire PCSrc,
    output wire ResultSrc,
    output wire MemWrite,
    output wire ALUSrc,
    output wire RegWrite, 
    output wire Branch,
    output wire [1:0] ImmSrc,
    output wire [2:0] ALUControl,
    output reg  [2:0] MemOp,

    // FPU
    output reg        UseFPU,
    output reg        FRegWrite,
    output reg        ReadDataFromF,
    output reg        WriteResultToF,
    output reg        StoreDataFromF,
    output reg        XResultFromFPU,
    output reg [2:0]  FPUControl
);

    wire [1:0] ALUOp;

    // REGWRITE BASE (vem do decoder)
    wire RegWrite_base;

    main_decoder MainDecoder (
        .op(op),
        .ResultSrc(ResultSrc),
        .MemWrite(MemWrite),
        .RegWrite(RegWrite_base),
        .Branch(Branch),
        .ALUSrc(ALUSrc),
        .ImmSrc(ImmSrc),
        .ALUOp(ALUOp)
    );

    alu_decoder ALUDecoder (
        .ALUOp(ALUOp),
        .funct3(funct3),
        .funct7_5(funct7[5]),
        .op_5(op[5]),
        .ALUControl(ALUControl)
    );

    assign PCSrc = Zero & Branch;

    // MEMOP
    always @(*) begin
        MemOp = 3'b000;

        case (op)
            7'b0000011: begin
                case (funct3)
                    3'b000: MemOp = 3'b001;
                    3'b001: MemOp = 3'b010;
                    3'b010: MemOp = 3'b000;
                    3'b100: MemOp = 3'b011;
                    3'b101: MemOp = 3'b100;
                endcase
            end

            7'b0100011: begin
                case (funct3)
                    3'b000: MemOp = 3'b001;
                    3'b001: MemOp = 3'b010;
                    3'b010: MemOp = 3'b000;
                endcase
            end
        endcase
    end

    // FPU CONTROL
    localparam OP_LOAD_FP  = 7'b0000111;
    localparam OP_STORE_FP = 7'b0100111;
    localparam OP_FP       = 7'b1010011;

    localparam FPU_ADD     = 3'b000;
    localparam FPU_MUL     = 3'b001;
    localparam FPU_INT2FP  = 3'b010;
    localparam FPU_FP2INT  = 3'b011;

    localparam F7_FADD_S   = 7'b0000000;
    localparam F7_FMUL_S   = 7'b0001000;
    localparam F7_FCVT_W_S = 7'b1100000;
    localparam F7_FCVT_S_W = 7'b1101000;

    always @(*) begin
    // defaults
    UseFPU         = 0;
    FRegWrite      = 0;
    ReadDataFromF  = 0;
    WriteResultToF = 0;
    StoreDataFromF = 0;
    XResultFromFPU = 0;
    FPUControl     = 0;

    case (op)

        // FLW
        OP_LOAD_FP: begin
            if (funct3 == 3'b010) begin
                FRegWrite      = 1;
                WriteResultToF = 1;
            end
        end

        // FSW
        OP_STORE_FP: begin
            if (funct3 == 3'b010) begin
                StoreDataFromF = 1;
            end
        end

        // OP FP
        OP_FP: begin
            case (funct7)

                // fadd.s
                7'b0000000: begin
                    UseFPU         = 1;
                    FRegWrite      = 1;
                    ReadDataFromF  = 1;
                    WriteResultToF = 1;
                    FPUControl     = FPU_ADD;
                end

                // fmul.s
                7'b0001000: begin
                    UseFPU         = 1;
                    FRegWrite      = 1;
                    ReadDataFromF  = 1;
                    WriteResultToF = 1;
                    FPUControl     = FPU_MUL;
                end

                // fcvt.w.s
                7'b1100000: begin
                    UseFPU         = 1;
                    ReadDataFromF  = 1;
                    XResultFromFPU = 1;
                    FPUControl     = FPU_FP2INT;
                end

                // fcvt.s.w
                7'b1101000: begin
                    UseFPU         = 1;
                    FRegWrite      = 1;
                    WriteResultToF = 1;
                    FPUControl     = FPU_INT2FP;
                end
            endcase
        end

    endcase
end
    assign RegWrite = RegWrite_base | XResultFromFPU;

endmodule
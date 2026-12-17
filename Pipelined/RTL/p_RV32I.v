`timescale 1ns/1ps

module p_RV32I #(
    parameter MEM_FILE = "program.hex",
    parameter DATA_FILE = "datamem.hex"
) (
    input wire clk,
    input wire reset,

    output wire Halt,

    output wire [31:0] imem_addr,
    input  wire [31:0] imem_rdata,

    output wire [31:0] dmem_addr,   
    output wire [31:0] dmem_wdata,   
    output wire [3:0]  dmem_wstrb,   
    output wire        dmem_we,      
    input  wire [31:0] dmem_rdata   
);

    wire StallF,StallD,FlushD,FlushE,RegWriteD,MemWriteD,ALUASrcD,ALUBsrcD,HaltD, 
        ZeroE,LessE,PCSrcE,PCmuxE;
    reg Halted, 
        HaltE,RegWriteE,MemWriteE,ALUASrcE,ALUBSrcE, 
        HaltM,RegWriteM,MemWriteM, 
        HaltW,RegWriteW;
    wire [1:0] ResultSrcD,ForwardAE,ForwardBE;
    reg [1:0] ResultSrcE, 
        ResultSrcM, 
        ResultSrcW;
    wire [2:0] MemOpD,ImmSrcD,BranchD;
    reg [2:0] MemOpE,BranchE,
        MemOpM;
    wire [3:0] ALUControlD;
    reg [3:0] ALUControlE,wstrbM;
    wire [4:0] Rs1D,Rs2D,RdD;
    reg [4:0] Rs1E,Rs2E,RdE,
        RdM,
        RdW;
    wire [31:0] PCF1,PCF,PCPlus4F,InstrF,
        RD1D,RD2D,ImmExtD,
        ALUResultE,SrcBE,PCTargetE;
    reg [31:0] PCD,InstrD,PCPlus4D,
        PCE,RD1E,RD2E,ImmExtE,PCPlus4E,WriteDataE,SrcAE,
        ALUResultM,WriteDataM,PCPlus4M,ReadDataM,wdataM,
        ReadDataW,ALUResultW,PCPlus4W,ResultW;



    always @(posedge clk) begin
        if (reset)
            Halted <= 1'b0;
        else if (HaltW)
            Halted <= 1'b1;      
    end

    wire stop = (HaltD & ~PCSrcE) | HaltE | HaltM | HaltW | Halted;
    assign Halt = HaltW | Halted;

    assign Rs1D = InstrD[19:15];
    assign Rs2D = InstrD[24:20];
    assign RdD = InstrD[11:7];

    always @(posedge clk) begin
        if(FlushD | stop | reset) begin
            InstrD <= 0;
        end

        else if(!StallD) begin
            InstrD <= InstrF;
            PCD <= PCF;
            PCPlus4D <= PCPlus4F;
        end
    end


    always @(posedge clk) begin

        if(FlushE | reset) begin
            RegWriteE <= 0;
            MemWriteE <= 0;
            ALUASrcE <= 0;
            ALUBSrcE <= 0;
            ResultSrcE <= 0;
            MemOpE <= 0;
            BranchE <= 0;
            ALUControlE <= 0;
            HaltE <= 0;
        end

        else begin
            RegWriteE <= RegWriteD;
            MemWriteE <= MemWriteD;
            ALUASrcE <= ALUASrcD;
            ALUBSrcE <= ALUBsrcD;
            ResultSrcE <= ResultSrcD;
            MemOpE <= MemOpD;
            BranchE <= BranchD;
            ALUControlE <= ALUControlD;
            PCE <= PCD;
            Rs1E <= Rs1D;
            Rs2E <= Rs2D;
            RdE <= RdD;
            RD1E <= RD1D;
            RD2E <= RD2D;
            ImmExtE <= ImmExtD;
            PCPlus4E <= PCPlus4D;
            HaltE <= HaltD;
        end
    end

    always @(posedge clk) begin
        
        if(reset) begin
            RegWriteM <= 0;
            MemWriteM <= 0;
            ResultSrcM <= 0;
            MemOpM <= 0;
            ALUResultM <= 0;
            WriteDataM <= 0;
            RdM <= 0;
            PCPlus4M <= 0;
            HaltM <= 0;
        end


        else begin
            RegWriteM <= RegWriteE;
            MemWriteM <= MemWriteE;
            ResultSrcM <= ResultSrcE;
            MemOpM <= MemOpE;
            ALUResultM <= ALUResultE;
            WriteDataM <= WriteDataE;
            RdM <= RdE;
            PCPlus4M <= PCPlus4E;
            HaltM <= HaltE;
        end

    end

    always @(posedge clk) begin
        if(reset) begin
            ALUResultW <= 0;
            ReadDataW <= 0;
            RdW <= 0;
            PCPlus4W <= 0;
            RegWriteW <= 0;
            ResultSrcW <= 0;
            HaltW <= 0;
        end

        else begin
            ALUResultW <= ALUResultM;
            ReadDataW <= ReadDataM;
            RdW <= RdM;
            PCPlus4W <= PCPlus4M;
            RegWriteW <= RegWriteM;
            ResultSrcW <= ResultSrcM;
            HaltW <= HaltM;
        end
    end


    assign PCF1 = (PCSrcE) ? PCTargetE : PCPlus4F;

    p_PCreg u_pcreg (
        .clk(clk), .reset(reset), .Halt(StallF | stop),
        .NextPC(PCF1), .PC(PCF)
    ); 

   
    assign imem_addr = PCF;
    assign InstrF = imem_rdata;

    assign PCPlus4F = PCF + 32'd4;

    p_ControlUnit u_controlunit (
        .opcode(InstrD[6:0]), .func3(InstrD[14:12]), .func7(InstrD[31:25]),
        .ImmSrc(ImmSrcD), .RegWrite(RegWriteD), .ALUASrc(ALUASrcD), .ALUBSrc(ALUBsrcD), .Branch(BranchD), .ResultSrc(ResultSrcD),
        .MemWrite(MemWriteD), .MemOp(MemOpD), .Halt(HaltD), .ALUControl(ALUControlD)
    );

    p_RegFile u_regfile (
        .clk(clk), .Ra(Rs1D), .Rb(Rs2D), .Rw(RdW),
        .busW(ResultW), .RegWr(RegWriteW), .busA(RD1D), .busB(RD2D)
    );

    p_ImmGen u_immgen (
        .instr(InstrD[31:7]), .ExtOp(ImmSrcD), .imm(ImmExtD)
    );

    always @(*) begin
        case (ForwardAE)
            2'b00: SrcAE = (ALUASrcE) ? PCE : RD1E;
            2'b01: SrcAE = (ALUASrcE) ? PCE : ResultW;
            2'b10: SrcAE = (ALUASrcE) ? PCE : ALUResultM; 
            default: SrcAE = (ALUASrcE) ? PCE :  RD1E;
        endcase
    end 

    always @(*) begin
        case (ForwardBE)
            2'b00: WriteDataE = RD2E;
            2'b01: WriteDataE = ResultW;
            2'b10: WriteDataE = ALUResultM; 
            default: WriteDataE = RD1E;
        endcase
    end

    assign SrcBE = (ALUBSrcE) ? ImmExtE : WriteDataE;


    p_ALU u_alu (
        .A(SrcAE), .B(SrcBE), .ALUctr(ALUControlE),
        .less(LessE), .zero(ZeroE), .result(ALUResultE)
    );

    p_BranchUnit u_branchunit (
        .Branch(BranchE), .zero(ZeroE), .less(LessE),
        .PCmuxE(PCmuxE), .PCSrcE(PCSrcE)
    );

    assign PCTargetE = (ImmExtE + ((PCmuxE) ? PCE : SrcAE)) & ~1;
   

    assign dmem_addr = ALUResultM;
    assign dmem_we = MemWriteM;

    always @(*) begin
        case(MemOpM[1:0])
            2'b00 : begin wstrbM = 4'b0001 << ALUResultM[1:0]; wdataM = {4{WriteDataM[7:0]}}; end
            2'b01 : begin wstrbM = ALUResultM[1] ? 4'b1100 : 4'b0011; wdataM = {2{WriteDataM[15:0]}}; end
            default : begin wstrbM = 4'b1111; wdataM = WriteDataM; end
        endcase
    end

    assign dmem_wstrb = MemWriteM ? wstrbM : 4'b0000;
    assign dmem_wdata = wdataM;

    wire [7:0] b = dmem_rdata[{ALUResultM[1:0], 3'b000} +: 8];
    wire [15:0] h = dmem_rdata[{ALUResultM[1], 4'b0000} +: 16];

    always @(*) begin
        case(MemOpM)
            3'b000 : ReadDataM = {{24{b[7]}}, b};
            3'b001 : ReadDataM = {{16{h[15]}}, h};
            3'b100 : ReadDataM = {24'b0, b};
            3'b101 : ReadDataM = {16'b0, h};
            default : ReadDataM = dmem_rdata;
        endcase
    end

    
    always @(*) begin
        case (ResultSrcW)
            2'b00: ResultW = ALUResultW;
            2'b01: ResultW = ReadDataW;
            2'b10: ResultW = PCPlus4W;
            default: ResultW = ALUResultW;
        endcase
    end

    p_HazardUnit u_hazardunit (
        .Rs1D(Rs1D), .Rs2D(Rs2D), .Rs1E(Rs1E), .Rs2E(Rs2E), .RdE(RdE), .RdM(RdM), .RdW(RdW),
        .PCSrcE(PCSrcE), .ResultSrcE0(ResultSrcE[0]), .RegWriteM(RegWriteM), .RegWriteW(RegWriteW),
        .StallF(StallF), .StallD(StallD), .FlushD(FlushD), .FlushE(FlushE), 
        .ForwardAE(ForwardAE), .ForwardBE(ForwardBE)
    );



endmodule

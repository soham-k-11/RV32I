`timescale 1ns/1ps

module RV32I #(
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

    wire RegWr, ALUAsrc, MemtoReg, MemWr, less, zero, PCAsrc, PCBsrc;
    wire [1:0] ALUBsrc;
    wire [2:0] ExtOp,Branch,MemOp;
    wire [3:0] ALUctr;
    wire [31:0] PC,instr,rs1,rs2,Result,busW,imm,alu1,NextPC,pc1,pc2,pc_sum;
    reg [31:0] alu2,datamem_out,wdata;
    reg [3:0] wstrb;


    PCreg u_pcreg (
        .clk(clk), .reset(reset), .Halt(Halt),
        .NextPC(NextPC), .PC(PC)
    );

    // InstrMem #(.MEM_FILE(MEM_FILE)) u_instrmem (
    //     .PC(PC), .instr(instr)
    // );
    assign imem_addr = PC;
    assign instr = imem_rdata;

    ControlUnit u_controlunit (
        .opcode(instr[6:0]), .func3(instr[14:12]), .func7(instr[31:25]),
        .ExtOp(ExtOp), .RegWr(RegWr), .ALUAsrc(ALUAsrc), .ALUBsrc(ALUBsrc),
        .ALUctr(ALUctr), .Branch(Branch), .MemtoReg(MemtoReg),
        .MemWr(MemWr), .MemOp(MemOp), .Halt(Halt)
    );

    RegFile u_regfile (
        .clk(clk), .Ra(instr[19:15]), .Rb(instr[24:20]), .Rw(instr[11:7]),
        .busW(busW), .RegWr(RegWr), .busA(rs1), .busB(rs2)
    );

    ImmGen u_immgen (
        .instr(instr[31:7]), .ExtOp(ExtOp), .imm(imm)
    );



    assign alu1 = (ALUAsrc == 0) ? rs1 : PC;

    always @(*) begin
        case(ALUBsrc)
            2'b00 : alu2 = 32'd4;
            2'b01 : alu2 = imm;
            2'b10 : alu2 = rs2;
            default : alu2 = rs2;
        endcase
    end

    ALU u_alu (
        .A(alu1), .B(alu2), .ALUctr(ALUctr),
        .less(less), .zero(zero), .result(Result)
    );

    // DataMem #(.DATA_FILE(DATA_FILE)) u_datamem (
    //     .Addr(Result), .DataIn(rs2), .MemOp(MemOp), .WrEn(MemWr),
    //     .clk(clk), .DataOut(datamem_out)
    // );

    assign dmem_addr = Result;
    assign dmem_we = MemWr;

    always @(*) begin
        case(MemOp[1:0])
            2'b00 : begin wstrb = 4'b0001 << Result[1:0]; wdata = {4{rs2[7:0]}}; end
            2'b01 : begin wstrb = Result[1] ? 4'b1100 : 4'b0011; wdata = {2{rs2[15:0]}}; end
            default : begin wstrb = 4'b1111; wdata = rs2; end
        endcase
    end

    assign dmem_wstrb = MemWr ? wstrb : 4'b0000;
    assign dmem_wdata = wdata;

    wire [7:0] b = dmem_rdata[{Result[1:0], 3'b000} +: 8];
    wire [15:0] h = dmem_rdata[{Result[1], 4'b0000} +: 16];

    always @(*) begin
        case(MemOp)
            3'b000 : datamem_out = {{24{b[7]}}, b};
            3'b001 : datamem_out = {{16{h[15]}}, h};
            3'b100 : datamem_out = {24'b0, b};
            3'b101 : datamem_out = {16'b0, h};
            default : datamem_out = dmem_rdata;
        endcase
    end

    assign busW = (MemtoReg == 0) ? Result : datamem_out;

    BranchUnit u_branchunit (
        .Branch(Branch), .zero(zero), .less(less),
        .PCAsrc(PCAsrc), .PCBsrc(PCBsrc)
    );

    assign pc1   = PCAsrc ? imm : 32'd4;
    assign pc2   = PCBsrc ? rs1 : PC;
    assign pc_sum = pc1 + pc2;
    assign NextPC = {pc_sum[31:1], 1'b0};

endmodule

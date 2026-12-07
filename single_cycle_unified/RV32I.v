`timescale 1ns/1ps

module RV32I #(
    parameter MEM_FILE = "program.hex",
    parameter DATA_FILE = "datamem.hex"
) (
    input wire clk,
    input wire reset,
    
    output wire Halt
);

    wire RegWr, ALUAsrc, MemtoReg, MemWr, less, zero, PCAsrc, PCBsrc;
    wire [1:0] ALUBsrc;    
    wire [2:0] ExtOp,Branch,MemOp;    
    wire [3:0] ALUctr;
    wire [31:0] PC,instr,rs1,rs2,Result,busW,imm,alu1,datamem_out,NextPC,pc1,pc2,pc_sum;
    reg [31:0] alu2;


    PCreg u_pcreg (
        .clk(clk), .reset(reset), .Halt(Halt),
        .NextPC(NextPC), .PC(PC)
    );

    InstrMem #(.MEM_FILE(MEM_FILE)) u_instrmem (
        .PC(PC), .instr(instr)
    );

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

    DataMem #(.DATA_FILE(DATA_FILE)) u_datamem (   
        .Addr(Result), .DataIn(rs2), .MemOp(MemOp), .WrEn(MemWr),
        .clk(clk), .DataOut(datamem_out)
    );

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


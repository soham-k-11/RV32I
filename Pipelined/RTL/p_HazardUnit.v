`timescale 1ns/1ps

module p_HazardUnit (
    input wire [4:0] Rs1D,
    input wire [4:0] Rs2D,
    input wire [4:0] Rs1E,
    input wire [4:0] Rs2E,
    input wire [4:0] RdE,
    input wire [4:0] RdM,
    input wire [4:0] RdW,
    input wire PCSrcE,
    input wire ResultSrcE0,
    input wire RegWriteM,
    input wire RegWriteW,

    output wire StallF,
    output wire StallD,
    output wire FlushD,
    output wire FlushE,
    output reg [1:0] ForwardAE,
    output reg [1:0] ForwardBE
);

wire lwStall = ResultSrcE0 & (RdE != 5'b0) & ((Rs1D == RdE) | (Rs2D == RdE));
assign StallF = lwStall;
assign StallD = lwStall;
assign FlushD = PCSrcE;
assign FlushE = lwStall | PCSrcE;

always @(*) begin
    if((Rs1E == RdM) & RegWriteM & (Rs1E != 5'b0)) ForwardAE = 2'b10;
    else if ((Rs1E == RdW) & RegWriteW & (Rs1E != 5'b0)) ForwardAE = 2'b01;
    else ForwardAE = 2'b00;
end

always @(*) begin
    if((Rs2E == RdM) & RegWriteM & (Rs2E != 5'b0)) ForwardBE = 2'b10;
    else if ((Rs2E == RdW) & RegWriteW & (Rs2E != 5'b0)) ForwardBE = 2'b01;
    else ForwardBE = 2'b00;
end


    
endmodule
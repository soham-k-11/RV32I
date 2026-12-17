`timescale 1ns/1ps

module soc_top #(
    parameter MEM_FILE = "program.hex",
    parameter DATA_FILE = "datamem.hex"
) (
    input wire clk,
    input wire reset,

    output wire Halt
);

    wire [31:0] imem_addr,imem_rdata,dmem_addr,dmem_wdata,dmem_rdata;
    wire [3:0] dmem_wstrb;
    wire dmem_we;

    p_RV32I u_core (
        .clk(clk), .reset(reset), .Halt(Halt),
        .imem_addr(imem_addr), .imem_rdata(imem_rdata),
        .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_wstrb(dmem_wstrb),
        .dmem_we(dmem_we), .dmem_rdata(dmem_rdata)
    );

    p_InstrMem #(.MEM_FILE(MEM_FILE)) u_instrmem (
        .PC(imem_addr), .instr(imem_rdata)
    );

    p_DataMem #(.DATA_FILE(DATA_FILE)) u_datamem (
        .Addr(dmem_addr), .DataIn(dmem_wdata), .wstrb(dmem_wstrb), .WrEn(dmem_we),
        .clk(clk), .DataOut(dmem_rdata)
    );

endmodule

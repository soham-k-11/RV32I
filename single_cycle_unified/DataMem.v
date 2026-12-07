`timescale 1ns/1ps

module DataMem #(
    parameter DATA_FILE = "datamem.hex"
) (
    input  wire [31:0] Addr,
    input  wire [31:0] DataIn,
    input  wire [2:0]  MemOp,
    input  wire WrEn,
    input  wire clk,
    output reg  [31:0] DataOut
);

    reg [31:0] mem [0:1023];

    initial $readmemh(DATA_FILE, mem);

    wire [9:0] idx  = Addr[11:2];
    wire [31:0] word = mem[idx];

    wire [4:0]  bsh  = {Addr[1:0], 3'b000};  
    wire [4:0]  hsh  = {Addr[1],   4'b0000};  

    wire [7:0]  b = word[bsh +: 8];
    wire [15:0] h = word[hsh +: 16];

    always @(*) begin
        case (MemOp)
            3'b000:  DataOut = {{24{b[7]}},  b};   // lb
            3'b001:  DataOut = {{16{h[15]}}, h};   // lh
            3'b010:  DataOut = word;               // lw
            3'b100:  DataOut = {24'b0, b};         // lbu
            3'b101:  DataOut = {16'b0, h};         // lhu
            default: DataOut = 32'b0;
        endcase
    end


    reg [31:0] w;
    always @(posedge clk) begin
        if (WrEn) begin
            w = mem[idx];
            case (MemOp)
                3'b000:  w[bsh +: 8]  = DataIn[7:0];    // sb
                3'b001:  w[hsh +: 16] = DataIn[15:0];   // sh
                3'b010:  w            = DataIn;         // sw
                default: ;
            endcase
            mem[idx] <= w;
        end
    end

endmodule
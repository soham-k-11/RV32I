`timescale 1ns/1ps

module p_DataMem #(
    parameter DATA_FILE = "datamem.hex"
) (
    input  wire [31:0] Addr,
    input  wire [31:0] DataIn,
    input  wire [3:0]  wstrb,
    input  wire WrEn,
    input  wire clk,
    output wire [31:0] DataOut
);

    reg [31:0] mem [0:1023];

    initial $readmemh(DATA_FILE, mem);

    wire [9:0] idx  = Addr[11:2];

    assign DataOut = mem[idx];

    always @(posedge clk) begin
        if (WrEn) begin
            if (wstrb[0]) mem[idx][7:0]   <= DataIn[7:0];
            if (wstrb[1]) mem[idx][15:8]  <= DataIn[15:8];
            if (wstrb[2]) mem[idx][23:16] <= DataIn[23:16];
            if (wstrb[3]) mem[idx][31:24] <= DataIn[31:24];
        end
    end

endmodule

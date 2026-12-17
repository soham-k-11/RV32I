`timescale 1ns/1ps

module p_PCreg (
    input  wire        clk,
    input  wire        reset,
    input  wire        Halt,
    input  wire [31:0] NextPC,

    output reg  [31:0] PC
);

    always @(posedge clk) begin
        if (reset)
            PC <= 32'd0;   
        else if (!Halt)
            PC <= NextPC;
    end

endmodule
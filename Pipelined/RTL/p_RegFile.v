`timescale 1ns/1ps

module p_RegFile (
    input wire clk,
    input wire [4:0] Ra,
    input wire [4:0] Rb,
    input wire [4:0] Rw,
    input wire [31:0] busW,
    input wire RegWr,

    output wire [31:0] busA,
    output wire [31:0] busB
);
    
    reg [31:0] regs [31:0];
    integer i;
    initial begin
        for (i = 0;i < 32;i = i+1) begin
            regs[i] = 32'b0;
        end
    end

    assign busA = (Ra == 5'd0) ? 32'b0 : regs[Ra];
    assign busB = (Rb == 5'd0) ? 32'b0 : regs[Rb];

    always @(negedge clk) begin
        if (RegWr && Rw != 5'd0)
            regs[Rw] <= busW;
    end

endmodule
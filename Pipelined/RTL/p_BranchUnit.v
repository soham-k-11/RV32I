`timescale 1ns/1ps

module p_BranchUnit (
    input wire [2:0] Branch,
    input wire zero,
    input wire less,

    output reg PCmuxE,
    output reg PCSrcE
);
    assign PCmuxE = (Branch==3'b010) ? 1'b0 : 1'b1; 
    always@(*) begin
        case(Branch)

            3'b100 : PCSrcE = zero;                          //beq
            3'b101 : PCSrcE = ~zero;                         //bne
            3'b110 : PCSrcE = less;                          //blt,bltu
            3'b111 : PCSrcE = ~less;                         //bge,bgeu
            3'b001 : PCSrcE = 1'b1;                          //jal
            3'b010 : PCSrcE = 1'b1;                          //jalr
            default : PCSrcE = 1'b0;
    
        endcase
    end

endmodule
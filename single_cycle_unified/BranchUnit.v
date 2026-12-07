`timescale 1ns/1ps

module BranchUnit (
    input wire [2:0] Branch,
    input wire zero,
    input wire less,

    output reg PCAsrc,
    output reg PCBsrc
);
    
    always@(*) begin
        PCAsrc = 1'b0;  //Select 4
        PCBsrc = 1'b0;  //Select PC
        case(Branch)

            3'b100 : PCAsrc = zero;                          //beq
            3'b101 : PCAsrc = ~zero;                         //bne
            3'b110 : PCAsrc = less;                          //blt,bltu
            3'b111 : PCAsrc = ~less;                //bge,bgeu
            3'b001 : PCAsrc = 1'b1;                          //jal
            3'b010 : begin PCAsrc = 1'b1; PCBsrc = 1'b1; end //jalr
            default : ;
    
        endcase
    end

endmodule
`timescale 1ns/1ps
module p_ALU (
    input wire [31:0] A,
    input wire [31:0] B,
    input wire [3:0] ALUctr,

    output wire less,
    output wire zero,
    output reg [31:0] result
);
    always @(*) begin
        
        case(ALUctr)

            4'b0000 :  result = A+B;
            4'b1000 :  result = A-B;
            4'b0001 :  result = A << B[4:0];
            4'b0010 :  result = ($signed(A) < $signed(B)) ? 1 : 0;
            4'b0011 :  result = (A < B) ? 1 : 0;
            4'b0100 :  result = A ^ B;
            4'b0101 :  result = A >> B[4:0];
            4'b1101 :  result = $signed(A) >>> B[4:0];
            4'b0110 :  result = A | B;
            4'b0111 :  result = A & B;
            4'b1111 :  result = B;

            default : result = 32'b0;

        endcase
    end
    assign zero = (result == 32'b0);
    assign less = result[0];
    
endmodule
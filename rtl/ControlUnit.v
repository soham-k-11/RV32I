`timescale 1ns/1ps

module ControlUnit(
    input wire [6:0] opcode,
    input wire [2:0] func3,
    input wire [6:0] func7,

    output reg [2:0] ExtOp,
    output reg RegWr,
    output reg ALUAsrc,
    output reg [1:0] ALUBsrc,
    output reg [3:0] ALUctr,
    output reg [2:0] Branch,
    output reg MemtoReg,
    output reg MemWr,
    output reg [2:0] MemOp,
    output reg Halt
);
    
    always @(*) begin
        ExtOp = 3'b000;
        RegWr = 1'b0;
        ALUAsrc = 1'b0;
        ALUBsrc = 2'b10;
        ALUctr = 4'b0000;
        Branch = 3'b000;
        MemtoReg = 1'b0;
        MemWr = 1'b0;
        MemOp = func3;
        Halt = 1'b0;
        case (opcode)
            7'b0110011: begin       //R-type
                RegWr = 1'b1;
                ALUctr = {func7[5],func3};
            end 

            7'b0010011 : begin      //I-type
                RegWr = 1'b1;
                ALUBsrc = 2'b01;
                ALUctr  = {func7[5] & (func3 == 3'b101), func3};
            end

            7'b0000011 : begin      //Loads (I-type)
                RegWr = 1'b1;
                ALUBsrc = 2'b01;
                MemtoReg = 1'b1;
            end

            7'b0100011 : begin      //Stores
                ExtOp = 3'b010;
                ALUBsrc = 2'b01;
                MemWr = 1'b1;
            end

            7'b1100011 : begin      //Branches
                ExtOp = 3'b011;
                case(func3)
                    3'b000 : begin Branch = 3'b100; ALUctr = 4'b1000; end
                    3'b001 : begin Branch = 3'b101; ALUctr = 4'b1000; end
                    3'b100 : begin Branch = 3'b110; ALUctr = 4'b0010; end
                    3'b110 : begin Branch = 3'b110; ALUctr = 4'b0011; end
                    3'b101 : begin Branch = 3'b111; ALUctr = 4'b0010; end
                    3'b111 : begin Branch = 3'b111; ALUctr = 4'b0011; end
                endcase
            end

            7'b1101111 : begin      //Jump (jal)
                ExtOp = 3'b100;
                RegWr = 1'b1;
                ALUAsrc = 1'b1;
                ALUBsrc = 2'b00;
                Branch = 3'b001;
            end

            7'b1100111 : begin      //Jump Register (jalr)
                RegWr = 1'b1;
                ALUAsrc = 1'b1;
                ALUBsrc = 2'b00;
                Branch = 3'b010;
            end

            7'b0110111 : begin      //Upper Immediate (lui)
                ExtOp = 3'b001;
                RegWr = 1'b1;
                ALUBsrc = 2'b01;
                ALUctr  = 4'b1111;
            end

            7'b0010111 : begin      //Upper Immediate (auipc)
                ExtOp = 3'b001;
                RegWr = 1'b1;
                ALUAsrc = 1'b1;
                ALUBsrc = 2'b01;                
            end

            7'b1110011 : if (func3 == 3'b000) Halt = 1'b1;     //System (ecall,ebreak)
                
            
        endcase
    end
    

endmodule
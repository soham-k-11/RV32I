`timescale 1ns/1ps

module p_ControlUnit(
    input wire [6:0] opcode,
    input wire [2:0] func3,
    input wire [6:0] func7,

    output reg [2:0] ImmSrc,
    output reg RegWrite,
    output reg ALUASrc,
    output reg ALUBSrc,
    output reg [3:0] ALUControl,
    output reg [2:0] Branch,
    output reg [1:0] ResultSrc,
    output reg MemWrite,
    output reg [2:0] MemOp,
    output reg Halt
);
    
    always @(*) begin
        ImmSrc = 3'b000;
        RegWrite = 1'b0;
        ALUASrc = 1'b0;
        ALUBSrc = 1'b0;
        ALUControl = 4'b0000;
        Branch = 3'b000;
        ResultSrc = 2'b00;
        MemWrite = 1'b0;
        MemOp = func3;
        Halt = 1'b0;
        case (opcode)
            7'b0110011: begin       //R-type
                RegWrite = 1'b1;
                ALUControl = {func7[5],func3};
            end 

            7'b0010011 : begin      //I-type
                RegWrite = 1'b1;
                ALUBSrc = 1'b1;
                ALUControl  = {func7[5] & (func3 == 3'b101), func3};
            end

            7'b0000011 : begin      //Loads (I-type)
                RegWrite = 1'b1;
                ALUBSrc = 1'b1;
                ResultSrc = 2'b01;
            end

            7'b0100011 : begin      //Stores
                ImmSrc = 3'b010;
                ALUBSrc = 1'b1;
                MemWrite = 1'b1;
            end

            7'b1100011 : begin      //Branches
                ImmSrc = 3'b011;
                case(func3)
                    3'b000 : begin Branch = 3'b100; ALUControl = 4'b1000; end
                    3'b001 : begin Branch = 3'b101; ALUControl = 4'b1000; end
                    3'b100 : begin Branch = 3'b110; ALUControl = 4'b0010; end
                    3'b110 : begin Branch = 3'b110; ALUControl = 4'b0011; end
                    3'b101 : begin Branch = 3'b111; ALUControl = 4'b0010; end
                    3'b111 : begin Branch = 3'b111; ALUControl = 4'b0011; end
                endcase
            end

            7'b1101111 : begin      //Jump (jal)
                ImmSrc = 3'b100;
                RegWrite = 1'b1;
                Branch = 3'b001;
                ResultSrc = 2'b10;
            end

            7'b1100111 : begin      //Jump Register (jalr)
                RegWrite = 1'b1;
                Branch = 3'b010;
                ResultSrc = 2'b10;
            end

            7'b0110111 : begin      //Upper Immediate (lui)
                ImmSrc = 3'b001;
                RegWrite = 1'b1;
                ALUBSrc = 1'b1;
                ALUControl  = 4'b1111;
            end

            7'b0010111 : begin      //Upper Immediate (auipc)
                ImmSrc = 3'b001;
                RegWrite = 1'b1;
                ALUASrc = 1'b1; 
                ALUBSrc = 1'b1;           
            end

            7'b1110011 : if (func3 == 3'b000) Halt = 1'b1;     //System (ecall,ebreak)

            default : ;    
            
        endcase
    end
    

endmodule
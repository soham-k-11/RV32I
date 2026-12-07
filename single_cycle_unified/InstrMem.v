`timescale 1ns/1ps

module InstrMem #(
    parameter MEM_FILE = "program.hex"
)
(
    input wire [31:0] PC,

    output wire [31:0] instr
);
    reg [31:0] mem [0:1023];   

    initial begin
        $readmemh(MEM_FILE, mem);
    end
    
    assign instr = mem[PC[11:2]]; 

endmodule
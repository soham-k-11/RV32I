`timescale 1ns/1ps
// Top-level testbench for the 5-stage pipelined RV32I core (p_RV32I).
//
// Runs one program until the core halts (ecall/ebreak), then checks gp (x3):
//   gp == 1        -> PASS
//   gp == 2*N + 1  -> FAIL in sub-test N
//   no halt        -> TIMEOUT
//
// Choose the program at compile time, e.g.
//   iverilog -g2012 -o sim -P tb_top.PROG=\"build/add.text.hex\" \
//            -P tb_top.DATA=\"build/add.data.hex\" rtl/*.v tb/tb_top.v
//   vvp sim            (add +vcd to dump waveforms to tb_top.vcd)

// Edit this if your register array has a different instance or array name
`define REGS dut.u_core.u_regfile.regs

module tb_top;

    parameter PROG       = "program.hex";
    parameter DATA       = "datamem.hex";
    parameter MAX_CYCLES = 100000;

    reg  clk = 1'b0;
    reg  reset = 1'b1;
    wire Halt;

    integer cycles = 0;
    integer i;

    soc_top #(.MEM_FILE(PROG), .DATA_FILE(DATA)) dut (
        .clk(clk), .reset(reset), .Halt(Halt)
    );

    always #5 clk = ~clk;

    always @(posedge clk)
        if (!reset) cycles <= cycles + 1;

    initial begin
        if ($test$plusargs("vcd")) begin
            $dumpfile("tb_top.vcd");
            $dumpvars(0, tb_top);
        end

        reset = 1'b1;
        repeat (2) @(posedge clk);
        #1 reset = 1'b0;

        fork
            begin : wait_halt
                wait (Halt === 1'b1);
                #1;
            end
            begin : watchdog
                repeat (MAX_CYCLES) @(posedge clk);
            end
        join_any
        disable fork;

        if (Halt !== 1'b1) begin
            $display("TIMEOUT  %-24s after %0d cycles, PC = %h", PROG, cycles, dut.u_core.PCF);
            dump_regs;
        end else if (`REGS[3] === 32'd1) begin
            $display("PASS     %-24s %0d cycles", PROG, cycles);
        end else begin
            $display("FAIL     %-24s sub-test %0d (gp = %h), halted at PC = %h",
                     PROG, `REGS[3] >> 1, `REGS[3], dut.u_core.PCF);
            dump_regs;
        end
        $finish;
    end

    task dump_regs;
        begin
            for (i = 0; i < 32; i = i + 4)
                $display("  x%-2d %h   x%-2d %h   x%-2d %h   x%-2d %h",
                         i, `REGS[i], i+1, `REGS[i+1], i+2, `REGS[i+2], i+3, `REGS[i+3]);
        end
    endtask

endmodule

# Startup code for C tests.
# Sets the stack pointer, calls main, and reports the result:
#   main returns 0 -> gp = 1 (PASS), otherwise gp = 2*ret + 1 (FAIL).
    .section .text.init
    .globl _start
_start:
    li   sp, 0x00011000         # top of the 4 KiB data memory
    li   gp, 0
    call main
    beqz a0, 1f
    slli gp, a0, 1
    ori  gp, gp, 1
    ecall
1:  li   gp, 1
    ecall

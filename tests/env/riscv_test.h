// Minimal test environment for a bare RV32I core (no CSRs, no traps).
// Replaces the standard riscv-tests "env/p/riscv_test.h".
//
// Convention used by every test:
//   * code starts at address 0
//   * the test finishes with ecall (your core halts)
//   * gp (x3) = 1        -> PASS
//   * gp (x3) = 2*N + 1  -> FAIL in sub-test N
#ifndef _ENV_MINIMAL_RV32I_H
#define _ENV_MINIMAL_RV32I_H

#define RVTEST_RV32U .macro init; .endm
#define RVTEST_RV64U RVTEST_RV32U

#define TESTNUM gp

#define RVTEST_CODE_BEGIN       \
        .section .text.init;    \
        .globl _start;          \
_start:                         \
        li TESTNUM, 0;

#define RVTEST_CODE_END         \
        unimp

#define RVTEST_PASS             \
        fence;                  \
        li TESTNUM, 1;          \
        ecall

#define RVTEST_FAIL             \
        fence;                  \
1:      beqz TESTNUM, 1b;       \
        sll TESTNUM, TESTNUM, 1;\
        or TESTNUM, TESTNUM, 1; \
        ecall

#define EXTRA_DATA

#define RVTEST_DATA_BEGIN       \
        EXTRA_DATA              \
        .align 4;               \
        .global begin_signature;\
begin_signature:

#define RVTEST_DATA_END         \
        .align 4;               \
        .global end_signature;  \
end_signature:

#endif

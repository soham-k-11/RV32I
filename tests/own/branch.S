# All six branches, taken and not taken, signed vs unsigned, forwards and backwards.
#include "riscv_test.h"
#include "check.h"

RVTEST_RV32U
RVTEST_CODE_BEGIN

    li   a0, -1          # 0xFFFFFFFF: smallest signed, largest unsigned
    li   a1, 1
    li   a2, 1

    # ---- should be taken (fall-through jumps to fail) ----
    TEST(2);  beq  a1, a2, 1f;  j fail; 1:
    TEST(3);  bne  a0, a1, 1f;  j fail; 1:
    TEST(4);  blt  a0, a1, 1f;  j fail; 1:     # -1 < 1 signed
    TEST(5);  bge  a1, a0, 1f;  j fail; 1:
    TEST(6);  bge  a1, a2, 1f;  j fail; 1:     # equal counts as >=
    TEST(7);  bltu a1, a0, 1f;  j fail; 1:     # 1 < 0xFFFFFFFF unsigned
    TEST(8);  bgeu a0, a1, 1f;  j fail; 1:
    TEST(9);  bgeu a1, a2, 1f;  j fail; 1:     # equal

    # ---- should not be taken ----
    TEST(10); beq  a0, a1, fail
    TEST(11); bne  a1, a2, fail
    TEST(12); blt  a1, a0, fail
    TEST(13); blt  a1, a2, fail                # equal is not less
    TEST(14); bge  a0, a1, fail
    TEST(15); bltu a0, a1, fail
    TEST(16); bltu a1, a2, fail
    TEST(17); bgeu a1, a0, fail

    # ---- x0 as an operand ----
    TEST(18); beq  x0, x0, 1f;  j fail; 1:
    TEST(19); bne  x0, a1, 1f;  j fail; 1:

    # ---- backward branch: count down from 10 ----
    TEST(20)
    li   t0, 10
    li   t1, 0
2:  addi t1, t1, 1
    addi t0, t0, -1
    bne  t0, x0, 2b
    CHECK(t1, 10)

    # ---- the instruction after a taken branch must not execute ----
    TEST(21)
    li   t2, 0
    beq  x0, x0, 1f
    addi t2, t2, 1         # skipped
1:  CHECK(t2, 0)

    # ---- branch to a far label (larger offset) ----
    TEST(22)
    beq  x0, x0, far
    j fail
    .skip 1024             # 256 zero words in between (never executed)
far:

    FINISH
RVTEST_CODE_END

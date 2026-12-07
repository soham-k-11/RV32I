# Register and immediate ALU instructions, including edge cases.
#include "riscv_test.h"
#include "check.h"

RVTEST_RV32U
RVTEST_CODE_BEGIN

    li   a0, 0x7FFFFFFF        # most positive
    li   a1, 0x80000000        # most negative
    li   a2, -1                # 0xFFFFFFFF
    li   a3, 1

    # ---- add / sub, wrap-around (no overflow detection in RISC-V) ----
    TEST(2);  add  t0, a0, a3;       CHECK(t0, 0x80000000)
    TEST(3);  add  t0, a2, a3;       CHECK(t0, 0)
    TEST(4);  sub  t0, a1, a3;       CHECK(t0, 0x7FFFFFFF)
    TEST(5);  sub  t0, a3, a2;       CHECK(t0, 2)

    # ---- addi with negative immediates (bit 30 set must not mean sub) ----
    TEST(6);  addi t0, a3, -1;       CHECK(t0, 0)
    TEST(7);  addi t0, x0, -2048;    CHECK(t0, 0xFFFFF800)
    TEST(8);  addi t0, x0, 2047;     CHECK(t0, 2047)

    # ---- logic ----
    li   s0, 0xFF00FF00
    li   s1, 0x0F0F0F0F
    TEST(9);  and  t0, s0, s1;       CHECK(t0, 0x0F000F00)
    TEST(10); or   t0, s0, s1;       CHECK(t0, 0xFF0FFF0F)
    TEST(11); xor  t0, s0, s1;       CHECK(t0, 0xF00FF00F)
    TEST(12); xori t0, s0, -1;       CHECK(t0, 0x00FF00FF)    # not
    TEST(13); andi t0, a2, -16;      CHECK(t0, 0xFFFFFFF0)    # negative imm with and
    TEST(14); ori  t0, x0, -1;       CHECK(t0, 0xFFFFFFFF)
    TEST(15); andi t0, s0, 0x7F0;    CHECK(t0, 0x00000700)

    # ---- set less than: signed vs unsigned ----
    TEST(16); slt   t0, a2, a3;      CHECK(t0, 1)   # -1 < 1
    TEST(17); sltu  t0, a2, a3;      CHECK(t0, 0)   # 0xFFFFFFFF > 1
    TEST(18); slt   t0, a1, a0;      CHECK(t0, 1)   # most negative < most positive
    TEST(19); sltu  t0, a1, a0;      CHECK(t0, 0)
    TEST(20); slt   t0, a3, a3;      CHECK(t0, 0)   # equal
    TEST(21); slti  t0, a2, 0;       CHECK(t0, 1)
    TEST(22); sltiu t0, a3, -1;      CHECK(t0, 1)   # imm sign-extends to 0xFFFFFFFF
    TEST(23); sltiu t0, a2, -1;      CHECK(t0, 0)
    TEST(24); sltiu t0, x0, 1;       CHECK(t0, 1)   # seqz idiom

    # ---- shifts ----
    li   s2, 0x80000001
    li   s3, 31
    li   s4, 33                      # only low 5 bits count -> 1
    TEST(25); sll  t0, a3, s3;       CHECK(t0, 0x80000000)
    TEST(26); sll  t0, s2, x0;       CHECK(t0, 0x80000001)  # shift by 0
    TEST(27); srl  t0, s2, s3;       CHECK(t0, 1)
    TEST(28); sra  t0, s2, s3;       CHECK(t0, 0xFFFFFFFF)
    TEST(29); sra  t0, s2, s4;       CHECK(t0, 0xC0000000)
    TEST(30); slli t0, a3, 31;       CHECK(t0, 0x80000000)
    TEST(31); srli t0, a1, 4;        CHECK(t0, 0x08000000)
    TEST(32); srai t0, a1, 4;        CHECK(t0, 0xF8000000)
    TEST(33); srai t0, a0, 4;        CHECK(t0, 0x07FFFFFF)  # positive: same as srli
    TEST(34); srai t0, s2, 0;        CHECK(t0, 0x80000001)

    # ---- x0 is always zero ----
    TEST(35); addi x0, x0, 5;        CHECK(x0, 0)
    TEST(36); add  x0, a2, a2;       CHECK(x0, 0)

    # ---- same register as source and destination ----
    TEST(37); li t1, 5;  add t1, t1, t1;   CHECK(t1, 10)

    FINISH
RVTEST_CODE_END

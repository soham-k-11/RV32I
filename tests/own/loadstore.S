# Loads and stores of every width at every byte position.
#include "riscv_test.h"
#include "check.h"

RVTEST_RV32U
RVTEST_CODE_BEGIN

    la   s0, buf            # 4 words, all zero at start

    # ---- word ----
    TEST(2);  li t0, 0x11223344; sw t0, 0(s0); lw t1, 0(s0); CHECK(t1, 0x11223344)

    # ---- byte loads from each position (little-endian: byte 0 = 0x44) ----
    TEST(3);  lbu t1, 0(s0);  CHECK(t1, 0x44)
    TEST(4);  lbu t1, 1(s0);  CHECK(t1, 0x33)
    TEST(5);  lbu t1, 2(s0);  CHECK(t1, 0x22)
    TEST(6);  lbu t1, 3(s0);  CHECK(t1, 0x11)

    # ---- halfword loads ----
    TEST(7);  lhu t1, 0(s0);  CHECK(t1, 0x3344)
    TEST(8);  lhu t1, 2(s0);  CHECK(t1, 0x1122)

    # ---- byte store to each position, neighbours unchanged ----
    li   t0, 0xFFFFFFA5     # only the low byte should be stored
    TEST(9);  sb t0, 0(s0); lw t1, 0(s0); CHECK(t1, 0x112233A5)
    TEST(10); sb t0, 1(s0); lw t1, 0(s0); CHECK(t1, 0x1122A5A5)
    TEST(11); sb t0, 2(s0); lw t1, 0(s0); CHECK(t1, 0x11A5A5A5)
    TEST(12); sb t0, 3(s0); lw t1, 0(s0); CHECK(t1, 0xA5A5A5A5)

    # ---- halfword stores, lower then upper half ----
    li   t0, 0xDEADBEEF     # only the low halfword should be stored
    TEST(13); sw x0, 4(s0); sh t0, 4(s0); lw t1, 4(s0); CHECK(t1, 0x0000BEEF)
    TEST(14); sh t0, 6(s0); lw t1, 4(s0); CHECK(t1, 0xBEEFBEEF)

    # ---- sign vs zero extension ----
    li   t0, 0x7F80FF01
    sw   t0, 8(s0)
    TEST(15); lb  t1, 0+8(s0); CHECK(t1, 0x00000001)
    TEST(16); lb  t1, 1+8(s0); CHECK(t1, 0xFFFFFFFF)
    TEST(17); lbu t1, 1+8(s0); CHECK(t1, 0x000000FF)
    TEST(18); lb  t1, 2+8(s0); CHECK(t1, 0xFFFFFF80)
    TEST(19); lb  t1, 3+8(s0); CHECK(t1, 0x0000007F)
    TEST(20); lh  t1, 0+8(s0); CHECK(t1, 0xFFFFFF01)
    TEST(21); lh  t1, 2+8(s0); CHECK(t1, 0x00007F80)
    TEST(22); lhu t1, 0+8(s0); CHECK(t1, 0x0000FF01)

    # ---- negative offsets ----
    addi s1, s0, 12
    TEST(23); li t0, 0x0BADF00D; sw t0, -12(s1); lw t1, 0(s0); CHECK(t1, 0x0BADF00D)
    TEST(24); lbu t1, -9(s1);  CHECK(t1, 0x0B)

    # ---- different words do not affect each other ----
    TEST(25)
    li   t0, 0x01010101
    sw   t0, 12(s0)
    lw   t1, 8(s0)
    CHECK(t1, 0x7F80FF01)

    # ---- a load into x0 is discarded ----
    TEST(26); lw x0, 0(s0); CHECK(x0, 0)

    # ---- load right after store to the same address ----
    TEST(27); li t0, 1234; sw t0, 12(s0); lw t1, 12(s0); CHECK(t1, 1234)

    # ---- preloaded data from the .data section ----
    TEST(28); la t2, init; lw t1, 0(t2); CHECK(t1, 0xCAFEBABE)
    TEST(29); lh t1, 6(t2); CHECK(t1, 0xFFFF8765)

    FINISH
RVTEST_CODE_END

    .data
RVTEST_DATA_BEGIN
buf:    .word 0, 0, 0, 0
init:   .word 0xCAFEBABE, 0x87654321
RVTEST_DATA_END

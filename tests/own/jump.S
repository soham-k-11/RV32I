# jal, jalr, lui, auipc: link values, targets and a nested call.
#include "riscv_test.h"
#include "check.h"

RVTEST_RV32U
RVTEST_CODE_BEGIN

    # ---- lui ----
    TEST(2);  lui t0, 0xFFFFF;        CHECK(t0, 0xFFFFF000)
    TEST(3);  lui t0, 0x12345;        CHECK(t0, 0x12345000)

    # ---- auipc: PC + (imm << 12). Code is linked at 0, so labels are absolute. ----
    TEST(4)
here:
    auipc t0, 0
    lui   t1, %hi(here)
    addi  t1, t1, %lo(here)
    bne   t0, t1, fail
    TEST(5)
here2:
    auipc t0, 1
    lui   t1, %hi(here2 + 0x1000)
    addi  t1, t1, %lo(here2 + 0x1000)
    bne   t0, t1, fail

    # ---- jal: target and link value (address of next instruction) ----
    TEST(6)
    jal   ra, 1f
after_jal:
    j     fail              # must not fall through here first
1:  lui   t1, %hi(after_jal)
    addi  t1, t1, %lo(after_jal)
    bne   ra, t1, fail

    # ---- jal with rd = x0 (plain jump) leaves x0 at 0 ----
    TEST(7)
    jal   x0, 1f
    j     fail
1:  CHECK(x0, 0)

    # ---- jalr with an offset ----
    TEST(8)
    la    t0, target8 - 8
    jalr  ra, 8(t0)
    j     fail
target8:

    # ---- jalr clears bit 0 of the target ----
    TEST(9)
    la    t0, target9
    addi  t0, t0, 1         # odd address
    jalr  x0, 0(t0)
    j     fail
target9:

    # ---- jalr with rd == rs1: target must use the OLD value ----
    TEST(10)
    la    t0, target10
    jalr  t0, 0(t0)
after10:
    j     fail
target10:
    lui   t1, %hi(after10)
    addi  t1, t1, %lo(after10)
    bne   t0, t1, fail

    # ---- call and return, nested two levels ----
    TEST(11)
    li    a0, 5
    call  add_ten_twice     # auipc + jalr
    CHECK(a0, 25)

    FINISH

# a0 = a0 + 20, by calling add_ten twice. Saves ra in s1.
add_ten_twice:
    mv    s1, ra
    call  add_ten
    call  add_ten
    mv    ra, s1
    ret

add_ten:
    addi  a0, a0, 10
    ret

RVTEST_CODE_END

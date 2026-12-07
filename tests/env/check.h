// Helpers for hand-written tests. Include after riscv_test.h.
// x31 (t6) is used as a scratch register, so tests should not use it.
#ifndef _CHECK_H
#define _CHECK_H

// Start sub-test n
#define TEST(n)              li TESTNUM, n

// Fail unless register == value
#define CHECK(reg, value)    li t6, value; bne reg, t6, fail

// End of every test: report pass/fail and halt
#define FINISH                \
        bne x0, TESTNUM, pass;\
fail:                         \
        RVTEST_FAIL;          \
pass:                         \
        RVTEST_PASS

#endif

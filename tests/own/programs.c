// Small "real" programs compiled with GCC for RV32I.
// No multiply/divide (not in RV32I) and no library calls.
// Returns 0 on success, or the number of the failing check.

static int data[12] = { 42, -7, 1000, 0, 13, -2048, 99, 5, 5, 77, -1, 300 };

static const int sorted[12] = { -2048, -7, -1, 0, 5, 5, 13, 42, 77, 99, 300, 1000 };

// Recursive: exercises the stack, call/return and saved registers
static int fib(int n)
{
    if (n < 2) return n;
    return fib(n - 1) + fib(n - 2);
}

static void bubble_sort(int *a, int n)
{
    for (int i = 0; i < n - 1; i++)
        for (int j = 0; j < n - 1 - i; j++)
            if (a[j] > a[j + 1]) {
                int t = a[j];
                a[j] = a[j + 1];
                a[j + 1] = t;
            }
}

// Byte-level work: reverse a string in place
static char text[] = "riscv-core";

static void reverse(char *s)
{
    char *e = s;
    while (*e) e++;
    e--;
    while (s < e) {
        char t = *s;
        *s++ = *e;
        *e-- = t;
    }
}

// Multiply using shifts and adds, the way software does it on RV32I
static unsigned soft_mul(unsigned a, unsigned b)
{
    unsigned r = 0;
    while (b) {
        if (b & 1) r += a;
        a <<= 1;
        b >>= 1;
    }
    return r;
}

int main(void)
{
    if (fib(15) != 610) return 1;

    bubble_sort(data, 12);
    for (int i = 0; i < 12; i++)
        if (data[i] != sorted[i]) return 2;

    reverse(text);
    const char *expect = "eroc-vcsir";
    for (int i = 0; expect[i]; i++)
        if (text[i] != expect[i]) return 3;

    if (soft_mul(1234, 5678) != 7006652u) return 4;
    if (soft_mul(0xFFFFFFFFu, 3) != 0xFFFFFFFDu) return 5;

    return 0;
}

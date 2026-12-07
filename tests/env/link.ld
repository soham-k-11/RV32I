/* Code at 0x0 (instruction memory), data at 0x10000 (data memory).
   Your data memory decodes only Addr[11:2], so 0x10000 is its word 0. */
OUTPUT_ARCH(riscv)
ENTRY(_start)
SECTIONS
{
  . = 0x00000000;
  .text : { *(.text.init) *(.text) *(.text.*) }

  . = 0x00010000;
  .data : {
    *(.data) *(.data.*) *(.sdata) *(.sdata.*)
    *(.rodata) *(.rodata.*) *(.srodata) *(.srodata.*)
    *(.sbss) *(.sbss.*) *(.bss) *(.bss.*) *(COMMON)
  }
}

OUTPUT_ARCH(riscv)
ENTRY(_start)

SECTIONS
{
    . = 0x00000000;
    .text : { *(.text.init) *(.text*) }

    . = 0x00001000;
    .data : { *(.data*) *(.sdata*) *(.rodata*) *(.bss*) *(.sbss*) }
}

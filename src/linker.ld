ENTRY(boot)
SECTIONS
{
    /* NOTE: CHANGE ADDRESS DEPENDING ON PLATFORM */
    . = 0x80400000;

    .text : 
    {
        . = ALIGN(8);
        KEEP(*(.text.boot))
        *(.text)
        *(.text.*)
    }

    .rodata :
    {
        . = ALIGN(8);
        *(.rodata)
        *(.rodata.*)
    }

    .data :
    {
        . = ALIGN(8);
        *(.data)
        *(.data.*)
    }

    .bss :
    {
        . = ALIGN(8);
        _bss_start = .;
        *(.bss)
        *(.bss*)

        *(COMMON)
        _bss_end = .;
    }
    .stack :
    {
        . = ALIGN(16);
        _stack_bottom = .;
        . += 8192;
        _stack_top = .; 

        /* technically not needed but I dont trust my skills*/
        . += 16;
        _stack_top = .;
    }

    _kernel_end = .;
}
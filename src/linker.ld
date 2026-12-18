ENTRY(boot)
SECTIONS
{
    /* NOTE: CHANGE ADDRESS DEPENDING ON PLATFORM */
    . = 0x80400000;

    .text : 
    {
        . = ALIGN(4096);
        . = ALIGN(8);
        _kernel_start = .;
        KEEP(*(.text.boot))
        
        . = ALIGN(16);
        KEEP(*(.text.trap_handler))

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
    }

    .fdt_memory :
    {
        . = ALIGN(16);
        _fdt_memory_start = .;
        . += 2048;
        _fdt_memory_end = .;
        . += 16;
    }

    .fdt_reserved_memory :
    {
        . = ALIGN(16);
        _fdt_reserved_memory_start = .;
        . += 2048;
        _fdt_reserved_memory_end = .;
        /* Not needed, i use this as a padding if my off by ones are okay */
        . += 16;
    }

    .fdt_memory_offset :
    {
        . = ALIGN(16);
        _fdt_memory_offset_start = .;
        . += 2048;
        _fdt_memory_offset_end = .;
        . += 16;
    }

    _kernel_end = .;
}
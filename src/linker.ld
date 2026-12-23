ENTRY(boot)
SECTIONS
{
    /* NOTE: CHANGE ADDRESS DEPENDING ON PLATFORM */
    . = 0x80400000;
    _kernel_start = .;

    .booting :
    {
        . = ALIGN(4096);
        KEEP(*(.text.boot))
        . = ALIGN(4096);
        _boot_end = .;
    }

    /* I think something here should tell my linker to just move PC to 0x80400000 */

    .text 0xC0000000 : AT(0x80400000 + (_boot_end - _kernel_start))
    {
        . = ALIGN(4096);

        . = ALIGN(16);
        KEEP(*(.text.trap_handler))

        *(.text)
        *(.text.*)
    }

    /* Needs its own page because it has read only permissions while .text has read + execute */
    .rodata :
    {
        . = ALIGN(4096);
        *(.rodata)
        *(.rodata.*)
    }

    /* 3 pages allocated lmao */
    /* Perfectly reasonable because 1 page per entry seperates data for memory regions listed by the FDT */

    .fdt_memory :
    {
        . = ALIGN(4096);
        _fdt_memory_start = .;
        . += 2048;
        _fdt_memory_end = .;
        . += 16;
    }

    .fdt_reserved_memory :
    {
        . = ALIGN(4096);
        _fdt_reserved_memory_start = .;
        . += 2048;
        _fdt_reserved_memory_end = .;
        /* Not needed, i use this as a padding if my off by ones are okay */
        . += 16;
    }

    .fdt_memory_offset :
    {
        . = ALIGN(4096);
        _fdt_memory_offset_start = .;
        . += 2048;
        _fdt_memory_offset_end = .;
        . += 16;
    }

    /* Allocate a stack guard page */
    .stack_guard :
    {
        . = ALIGN(4096);
        . += 1;
        . = ALIGN(4096);
    }

    /* 2 pages for the stack */
    .stack :
    {
        . = ALIGN(4096);
        _stack_bottom = .;
        . += 8192;
        _stack_top = .; 
    }

    /* uhhhh... ill just reserve 4mb for mister mmu */
    /* the kernel's entire page table will be allocated here and will be STATIC: meaning that it should not change after initialization */
    .page_table :
    {
        . = ALIGN(4194304);
        _page_table_start = .;
        . += 1;
        . = ALIGN(4194304);
        _page_table_end = .; 
    }

    /* mainly for me: I know I'm gonna do some bullshit and I need mr mmu to tell me that what I did was bullshit */
    .page_table_guard :
    {
        . = ALIGN(4096);
        . += 1;
        . = ALIGN(4096);
    }

    /* dynamic pages go last, will be covered by mega pages */
    /* Lowkey too lazy to give finer controls. Kernel will just mega-page this */
    /* Easier for linearly mapping. I'm not trying to do any quadratic allocations or some bullshit*/
    .data :
    {
        . = ALIGN(4194304);
        *(.data)
        *(.data.*)
    }

    /* idk how many pages this is */
    /* since the .data and .bss section will share the same permissions, .bss doesnt need its own megapage */
    /* Enough for there to just be a difference in where .bss starts and where it ends in the kernel's interpretation of memory */
    /* does not need to be seperated with .data (they have the same permissions) */
    .bss :
    {
        . = ALIGN(4096);
        _bss_start = .;
        *(.bss)
        *(.bss*)

        *(COMMON)
        _bss_end = .;
    }
    _kernel_end = .;
}
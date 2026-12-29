ENTRY(boot)
SECTIONS
{
    /* NOTE: CHANGE ADDRESS DEPENDING ON PLATFORM */
    . = 0x80400000;
    _boot_code_start = .;
    .booting :
    {
        . = ALIGN(4096);
        KEEP(*(.booting))
        KEEP(*(.booting.paging_setup))
        . = ALIGN(4096);
        _boot_code_end = .;
    }

    .boot_stack :
    {
        . = ALIGN(4096);
        _boot_stack_bottom = .;
        . += 1;
        . = ALIGN(4096);
        _boot_stack_top = .;
    }
    _boot_end = .;
    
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
    _physical_end = .;

    .text 0xC0000000 : AT(_physical_end)
    {
        . = ALIGN(4096);
        _kernel_code_start = .; 

        KEEP(*(.text.trap_handler))

        *(.text)
        *(.text.*)
        . = ALIGN(4096);
        _kernel_code_end = .;
    }

    /* Needs its own page because it has read only permissions while .text has read + execute */
    .rodata :
    {
        . = ALIGN(4096);
        _rodata_start = .;
        *(.rodata)
        *(.rodata.*)

        /* Gemini Debugged this... turns out ehframe and got can be a pain in the ass lmao */
        /* There was just a giant hole in .rodata that I didn't map because of them */
        *(.eh_frame)
        *(.got)
        *(.got.*)
        . = ALIGN(4096);
        _rodata_end = .;
    }

    /* 3 pages allocated lmao */
    /* Perfectly reasonable because 1 page per entry seperates data for memory regions listed by the FDT */

    .fdt_memory :
    {
        . = ALIGN(4096);
        _fdt_reserves_start = .;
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
        . = ALIGN(4096);
        _fdt_reserves_end = .;
    }

    /* Allocate a stack guard page */
    .stack_guard :
    {
        . = ALIGN(4096);
        _stack_guard_bottom = .;
        . += 1;
        . = ALIGN(4096);
        _stack_guard_top = .;
    }

    /* 2 pages for the stack */
    .stack :
    {
        . = ALIGN(4096);
        _stack_bottom = .;
        . += 8192;
        _stack_top = .; 
    }

    /* dynamic pages go last, will be covered by mega pages */
    /* Lowkey too lazy to give finer controls. Kernel will just mega-page this */
    /* Easier for linearly mapping. I'm not trying to do any quadratic allocations or some bullshit*/
    .data :
    {
        . = ALIGN(4194304);
        _data_start = .;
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
        . = ALIGN(4194304);
        _bss_end = .;
    }
    _kernel_end = .;
    _kernel_size = (_boot_code_end - _boot_code_start) + (_boot_stack_top - _boot_stack_bottom) + (_page_table_end - _page_table_start) + (_kernel_code_end - _kernel_code_start) + (_rodata_end - _rodata_start) + (_fdt_memory_end - _fdt_memory_start) + (_fdt_memory_offset_end - _fdt_memory_offset_start) + (_fdt_reserved_memory_end - _fdt_reserved_memory_start) + (_stack_guard_top - _stack_guard_bottom) + (_stack_top - _stack_bottom) + (_bss_end - _data_start) + (_data_start - _stack_top) + (_page_table_start - _boot_end);
}
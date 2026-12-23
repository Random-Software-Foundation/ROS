module kernel;

import video;
import kfdt;
import dstdlib;
import kstdlib;
import cstdlib;

@nogc:
nothrow:
@live:

@system
extern(C) void kernel_setup(size_t HART_ID, void* DEVICE_TREE_POINTER){
    putchar('\n');

    putstr("Starting Stage 1 Kernel");
    putchar('\n');

    //initialized memory
    memset(&_bss_start, 0, ((cast(size_t)&_bss_end) - (cast(size_t)&_bss_start)));
    putstr("Initialized Memory");
    putchar('\n');

    //initialize memory for the fdt processor
    memset(cast(void *)&_fdt_memory_start, 0, (cast(size_t)&_fdt_memory_end - cast(size_t)&_fdt_memory_start));
    putstr("Initialized memory block for /memory storage.\n");

    //initialize reserved-memory for fdt processor
    memset(cast(void *)&_fdt_reserved_memory_start, 0, (cast(size_t)&_fdt_reserved_memory_end- cast(size_t)&_fdt_reserved_memory_start));
    putstr("Initialized memory block for /reserved-memory storage.\n");

    memset(cast(void *)&_fdt_memory_offset_start, 0, (cast(size_t)&_fdt_memory_offset_end - cast(size_t)&_fdt_memory_offset_start));
    putstr("Initialized memory block for the reserved offset block storage.\n");

    memset(cast(void *)&_page_table_start, 0, cast(size_t)&_page_table_end - cast(size_t)&_page_table_start);
    putstr("Initialized memory block for the kernel's static page table.\n");

    init_fdt(cast(FDT_HEADER *)DEVICE_TREE_POINTER);

    putchar('\n');
    putstr("OK.");
    putchar('\n');

    kernel(HART_ID);

    return;
}

@trusted
@live
extern(C) void kernel(size_t HART_ID){
    {
        putstr("Starting Stage 2 kernel...");
        putchar('\n');
    }

    {
        putstr("Kernel ends at: ");
        print_uint(cast(size_t)&_kernel_end);
        putchar('\n');
    }
    
    {
        putstr("Device Tree Blob starts at: ");
        
        print_uint(get_fdt_start());
        putchar('\n');
    }

    {
        putstr("Device Tree Blob ends at: ");
        print_uint(get_fdt_end());
        putchar('\n');
    }

    {
        println("Available Memory regions:");
        print_memory_regions();

        println("Reserved memory regions.");
        print_uint(cast(size_t)0x80400000);
        putstr(" ~ ");
        print_uint(cast(size_t)&_kernel_end);
        println();

        print_uint(cast(size_t)get_fdt_start());
        putstr(" ~ ");
        print_uint(cast(size_t)get_fdt_end());
        println();

        print_reserved_memory_regions();
    }

    //insert funny crash
    asm @nogc nothrow{
        `
            unimp
        `
        :
        :
        :;
    }

    PANIC("No panic :)");
}
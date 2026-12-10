module kernel;

import cstdlib;
import video;
//import fdt;
import kfdt;
import dstdlib;
import kstdlib;

extern(C) extern __gshared ubyte _bss_start;
extern(C) extern __gshared ubyte _bss_end;
extern(C) extern __gshared ubyte _kernel_end;

@nogc:
nothrow:

@system
extern(C) void kernel_setup(size_t HART_ID, void* DEVICE_TREE_POINTER){
    putchar('\n');

    putstr("Starting Stage 1 Kernel");
    putchar('\n');

    //initialized memory
    memset(&_bss_start, 0, ((cast(size_t)&_bss_end) - (cast(size_t)&_bss_start)));
    putstr("Initialized Memory");
    putchar('\n');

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
    
    putstr("Starting Stage 2 kernel...");
    putchar('\n');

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
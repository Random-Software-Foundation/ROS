module kernel;

import cstdlib;
import video;
import fdt;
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

    //boot core
    {
        putstr("Booted core: ");
        uint b_core = (cast(FTB_HEADER *)DEVICE_TREE_POINTER).BOOT_CPU_CORE;
        print_int(cast(size_t)b_core);
        putchar('\n');
    }

    //counting cores
    {
        putstr("Identifying Hardware Threads (HART)");
        putchar('\n');
    }

    //display the FDT
    display_fdt_from_header(DEVICE_TREE_POINTER);

    putchar('\n');
    putchar('\n');

    //display memory region
    PAIRS!(void *) memory_map = fetch_memory_map(DEVICE_TREE_POINTER);
    
    if(memory_map.a !is null){
        putstr("Memory section given: ");
        putchar('\n');
        display_fdt_same_depth(DEVICE_TREE_POINTER, memory_map.a);
        putchar('\n');
    }
    
    if(memory_map.b !is null){
        putstr("Reserved Memory: ");
        putchar('\n');
        display_fdt_same_depth(DEVICE_TREE_POINTER, memory_map.b);
        putchar('\n');
    }

    //tell user where the kernel has chosen the free RAM to be at on initialization
    DYNAMIC_PAIR!(void *, size_t) free_ram = get_memory(DEVICE_TREE_POINTER, cast(uint *)memory_map.a);
    putstr("ROS concluded that free ram shall be taken at: ");
    print_uint(cast(size_t)free_ram.a);
    putstr(" ~ ");
    print_uint((cast(size_t)free_ram.a + free_ram.b));
    putchar('\n');

    FTD_RESMEM_ENTRY_SEGMENT *legacy_invalid_regions = get_legacy_memory(DEVICE_TREE_POINTER);
    putstr("Reserved memory in legacy denotations: ");
    for(size_t i = 0; cast(size_t)(SWAP(legacy_invalid_regions[i].address)) != 0 && cast(size_t)(SWAP(legacy_invalid_regions[i].size)) != 0; i++){
        putstr("Reservation: ");
        print_uint(i);
        putchar('\n');
        print_uint(cast(size_t)(SWAP(legacy_invalid_regions[i].address)));
        putstr(" ~ ");
        print_uint((cast(size_t)SWAP(legacy_invalid_regions[i].address) + cast(size_t)SWAP(legacy_invalid_regions[i].size)));
        putchar('\n');
    }
    putchar('\n');
    putstr("OK.");
    putchar('\n');

    kernel(HART_ID, DEVICE_TREE_POINTER, legacy_invalid_regions);

    return;
}

@trusted
@live
extern(C) void kernel(size_t HART_ID, void *DEVICE_TREE_POINTER, FTD_RESMEM_ENTRY_SEGMENT *legacy_invalid_regions){
    
    putstr("Starting Stage 2 kernel...");
    putchar('\n');

    {
        putstr("Kernel ends at: ");
        print_uint(cast(size_t)&_kernel_end);
        putchar('\n');
    }
    
    {
        putstr("Device Tree Blob starts at: ");
        
        print_uint(cast(size_t)DEVICE_TREE_POINTER);
        putchar('\n');
    }

    {
        putstr("Device Tree Blob ends at: ");
        size_t ftb_end = cast(size_t)DEVICE_TREE_POINTER + SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).SIZE);
        print_uint(ftb_end);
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
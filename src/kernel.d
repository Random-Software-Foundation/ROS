module kernel;

import cstdlib;
import video;
import fdt;
import dstdlib;
import kstdlib;

extern(C) extern __gshared ubyte _bss_start;
extern(C) extern __gshared ubyte _bss_end;

@nogc:
nothrow:

@system
extern(C) void kernel_setup(size_t HART_ID, void* DEVICE_TREE_POINTER){
    putchar('\n');

    putstr("Starting Kernel");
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
    
    //find invalid regions in memory
    PAIRS!(void*) *legacy_invalid_regions;
    size_t legacy_invalid_entry_amt;
    {
        putstr("Checking Invalid Regions in Memory");
        putchar('\n');
        size_t amount = 0;

        size_t offset = SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).res_mem_offset);
        size_t *chunks = cast(size_t *)(cast(ubyte *)DEVICE_TREE_POINTER + offset);

        {
            size_t *copy = chunks;
            for(int i = 0; !(*copy == 0 && *(copy + 1) == 0); i++){
                amount = amount + 1;
                copy = copy + 1;
            }
            amount = amount / 2;
        }
        legacy_invalid_regions = cast(PAIRS!(void *)*)chunks;
        legacy_invalid_entry_amt = amount;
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

    //Display all valid and invalid regions in memory
    {
        putstr("Memory regions:");
        putchar('\n');

        if(!legacy_invalid_entry_amt){
            putstr("None indicated by memreserve");
            putchar('\n');
        }

        for(int i = 0; i<legacy_invalid_entry_amt; i++){
            print_uint(SWAP(cast(size_t)legacy_invalid_regions[i].a));
            putstr(" ~ ");
            print_uint(SWAP(cast(size_t)legacy_invalid_regions[i].a) + SWAP(cast(size_t)legacy_invalid_regions[i].b));
            putchar('\n');
        }
    }

    putstr("OK.");
    return;
}

@trusted
@live
extern(C) void kernel(size_t HART_ID, void *DEVICE_TREE_POINTER, void *LEGACY_MEMORY_REGIONS, size_t LMR_AMT, void *MEMORY, void *RESERVED_MEMORY){
    PANIC("No panic :)");
}
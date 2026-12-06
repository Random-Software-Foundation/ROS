module kernel;

import ldc.attributes;
import ldc.llvmasm;
import cstdlib;
import video;

extern(C) extern __gshared ubyte _bss_start;
extern(C) extern __gshared ubyte _bss_end;

@nogc:
nothrow:

struct SBI_RETURN{
    size_t error;
    size_t value;
};

extern(C) struct FTB_HEADER{
    uint MAGIC;
    uint SIZE;
    uint structure_offset;
    uint strings_offset;
    uint res_mem_offset; //reserved memory offset
    uint VERSION;
    uint LAST_COMPATIBLE;
    uint BOOT_CPU_CORE;
    uint STRINGS_SIZE;
    uint STRUCTURE_SIZE;

    void verify(){
        if(MAGIC != 0xEDFE0DD0){
            PANIC("Invalid DEVICE TREE HEADER");
        }
        return;
    }
}

@system
@nogc 
nothrow 
extern(C) SBI_RETURN create_exception(
    size_t a0,
    size_t a1,
    size_t a2,
    size_t a3,
    size_t a4,
    size_t a5,
    size_t a6,
    size_t a7
){
    size_t err;
    size_t val;

    asm @nogc nothrow{
        `
        mv a0, %2
        mv a1, %3
        mv a2, %4
        mv a3, %5
        mv a4, %6
        mv a5, %7
        mv a6, %8
        mv a7, %9
        ecall
        mv %0, a0
        mv %1, a1
        `
        : "=r" (err), "=r" (val)
        : "r"(a0),"r"(a1),"r"(a2),"r"(a3),"r"(a4),"r"(a5),"r"(a6),"r"(a7)
        : "a0", "a1", "a2", "a3", "a4", "a5", "a6", "a7", "memory";
    }

    SBI_RETURN ret;
    ret.error = err;
    ret.value = val;
    return ret;
}

@system
extern(C) void __assert(const(char)* msg, const(char)* file, uint line) {
    puts(msg);
    for(;;){
        __asm(
            "wfi\n",""
        );
    }
}

@system
extern(C) noreturn PANIC(string msg){
    putstr(msg);
    for(;;){
        __asm(
            "wfi\n",""
        );
    }
}

@system WARNING(string msg){
    putstr(msg);
    return;
}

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
        print_int(cast(size_t)b_core, 0);
        putchar('\n');
    }

    //counting cores
    {
        putstr("Identifying Hardware Threads (HART)");
        putchar('\n');
    }

    //find invalid regions in memory
    {
        putstr("Checking Invalid Regions in Memory");
        putchar('\n');
    }
    

    //Display all valid and invalid regions in memory
    {
        putstr("Memory regions:");
        putchar('\n');
    }

    return;
}
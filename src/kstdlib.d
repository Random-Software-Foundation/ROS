module kstdlib;
import video;
import ldc.llvmasm;
import ldc.attributes; 

@nogc:
nothrow:
extern(C):
@live:
@trusted:

alias uintptr_t = uint;

struct MEMORY_REGIONS_DESCRIPTOR{
    void *region_start;
    size_t size;
}

//about the kernel
__gshared const ubyte _boot_code_start;
__gshared const void *kernel_start = cast(void *)0x80400000;
extern __gshared size_t _kernel_size;

//64 entries
const memory_region_entry_count = 128;

extern __gshared ulong _fdt_memory_start;
extern __gshared ulong _fdt_memory_end;

extern __gshared ulong _fdt_reserved_memory_start;
extern __gshared ulong _fdt_reserved_memory_end;

extern __gshared ulong _fdt_memory_offset_start;
extern __gshared ulong _fdt_memory_offset_end;

//page table stuff
extern __gshared byte _page_table_start;
extern __gshared byte _page_table_end;

extern __gshared byte _physical_end;

extern __gshared byte _kernel_code_start;
extern __gshared byte _kernel_code_end;

extern __gshared byte _rodata_start;
extern __gshared byte _rodata_end;

extern __gshared byte _fdt_reserves_start;
extern __gshared byte _fdt_reserves_end;

extern __gshared byte _stack_guard;

extern __gshared byte _stack_bottom;
extern __gshared byte _stack_top;

extern __gshared byte _data_start;
extern __gshared ubyte _bss_start;
extern __gshared ubyte _bss_end;
extern __gshared ubyte _kernel_end;

noreturn PANIC(string msg){
    putstr(msg);
    putchar('\n');
    for(;;){
        __asm(
            "wfi\n",""
        );
    }
}

void WARNING(string msg){
    putstr(msg);
    return;
}

struct SBI_RETURN{
    size_t error;
    size_t value;
};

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
module kernel;

import ldc.attributes;
import ldc.llvmasm;
import cstdlib;
import video;

extern(C) extern __gshared ubyte _bss_start;
extern(C) extern __gshared ubyte _bss_end;

@nogc:
nothrow:

enum uint FDT_BEGIN_NODE = 0x00000001;
enum uint FDT_END_NODE   = 0x00000002;
enum uint FDT_PROP       = 0x00000003;
enum uint FDT_NOP        = 0x00000004;
enum uint FDT_END        = 0x00000009;

struct SBI_RETURN{
    size_t error;
    size_t value;
};

struct PAIRS(T){
    T a;
    T b;
}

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

T SWAP(T)(T a){
    T x = 0;
    for(int i = 0; i < T.sizeof; i++){
        x = x << 8;
        x = x + (a&0xFF);
        a = a >> 8;
    }
    return x;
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

    //walk the tree AHHHHHHHH
    {
        uint *tree = cast(uint *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).structure_offset));
        char *str_holdings = cast(char *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).strings_offset));
        size_t offset = 0;
        size_t depth = 0;

        if(SWAP(tree[0]) != FDT_BEGIN_NODE){
            PANIC("tree is not treeing");
        }
        else{
            offset++;
            putstr("ROOT\n");
            depth++;
            offset++;
        }

        for(; offset<SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).STRUCTURE_SIZE)/uint.sizeof; offset++){
            for(int i = 0; i<depth; i++){
                putchar('\t');
            }
            switch(SWAP(tree[offset])){
                case FDT_END:
                    goto leave;
                case FDT_END_NODE:
                    depth--;
                    break;
                case FDT_BEGIN_NODE:
                    depth++;
                    
                    offset++;
                    char *s = cast(char *)(&tree[offset]);
                    size_t length = puts(s) + 1;

                    offset = offset + length/(uint.sizeof) + ((length%(uint.sizeof)) != 0) * 1;
                    offset--;
                    break;
                case FDT_NOP:
                    break;
                case FDT_PROP:
                    //check length
                    offset++;
                    size_t length = SWAP(tree[offset]);
                    
                    //get name offset in strings
                    offset++;
                    size_t nameoff = SWAP(tree[offset]);
                    puts(&(str_holdings)[nameoff]);

                    //this is the other thingy
                    offset++;
                    char *str = cast(char *)(&tree[offset]);

                    if(length > 0 && !str[length - 1]){
                        puts(str);
                    }

                    offset = offset + length/(uint.sizeof) + ((length%(uint.sizeof)) != 0) * 1;
                    offset--;
                    break;
                default:
                    PANIC("Could not parse struct block");
            }
        }
        leave:
        putchar('\n');
    }    

    //Display all valid and invalid regions in memory
    {
        putstr("Memory regions:");
        putchar('\n');

        if(!legacy_invalid_entry_amt){
            putstr("None indicated by memreserve");
            putchar('\n');
        }

        for(int i = 0; i<legacy_invalid_entry_amt; i++){
            print_uint(SWAP(cast(size_t)legacy_invalid_regions[i].a), 0);
            putstr(" ~ ");
            print_uint(SWAP(cast(size_t)legacy_invalid_regions[i].a) + SWAP(cast(size_t)legacy_invalid_regions[i].b), 0);
            putchar('\n');
        }
    }

    putstr("OK.");
    return;
}
module fdt;

import dstdlib;
import cstdlib;
import video;
import kstdlib;

@nogc:
nothrow:

enum uint FDT_BEGIN_NODE = 0x00000001;
enum uint FDT_END_NODE   = 0x00000002;
enum uint FDT_PROP       = 0x00000003;
enum uint FDT_NOP        = 0x00000004;
enum uint FDT_END        = 0x00000009;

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
void display_fdt(void *DEVICE_TREE_POINTER){
    uint *tree = cast(uint *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).structure_offset));
    char *str_holdings = cast(char *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).strings_offset));
    size_t offset = 0;
    size_t depth = 0;

    if(SWAP(tree[0]) != FDT_BEGIN_NODE){
        PANIC("FDT tree is not treeing");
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
    return;
}

@system
void *walk_fdt(void *DEVICE_TREE_POINTER, const char *COMPATIBLE){
    uint *tree = cast(uint *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).structure_offset));
    char *str_holdings = cast(char *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).strings_offset));
    size_t offset = 0;
    size_t depth = 0;

    void *ret = null;

    return ret;
}

@system
void *find_reserved_memory_fdt(void *DEVICE_TREE_POINTER){
    uint *tree = cast(uint *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).structure_offset));
    char *str_holdings = cast(char *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).strings_offset));
    size_t offset = 0;
    size_t depth = 0;

    void *ret = null;

    return ret;
}
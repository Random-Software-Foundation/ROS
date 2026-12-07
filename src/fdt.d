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

extern(C):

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
void display_fdt_from_header(void *DEVICE_TREE_POINTER){
    uint *tree = cast(uint *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).structure_offset));
    char *str_holdings = cast(char *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).strings_offset));
    size_t offset = 0;
    size_t depth = 0;

    if(SWAP(tree[0]) != FDT_BEGIN_NODE){
        PANIC("FDT tree is not treeing");
    }
    for(; offset<SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).STRUCTURE_SIZE)/uint.sizeof; offset++){
        switch(SWAP(tree[offset])){
            case FDT_END:
                goto leave;
            case FDT_END_NODE:
                depth--;
                if(depth == 0){
                    return;
                }
                for(int i = 0; i<depth; i++){
                    putchar('\t');
                }
                putstr("NODE_END");
                putchar('\n');
                break;
            case FDT_BEGIN_NODE:
                for(int i = 0; i<depth; i++){
                    putchar('\t');
                }
                putstr("NODE_START");
                putchar('\n');

                depth++;
                offset++;

                for(int i = 0; i<depth; i++){
                    putchar('\t');
                }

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
                for(int i = 0; i<depth; i++){
                    putchar('\t');
                }
                size_t nameoff = SWAP(tree[offset]);
                puts(&(str_holdings)[nameoff]);

                //this is the other thingy
                offset++;
                char *str = cast(char *)(&tree[offset]);

                if(length > 0 && !str[length - 1]){
                    for(int i = 0; i<depth; i++){
                        putchar('\t');
                    }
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
void display_fdt_same_depth(void*DEVICE_TREE_POINTER, void *TREE){
    uint *tree = cast(uint *)TREE;
    char *str_holdings = cast(char *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).strings_offset));
    size_t offset = 0;
    size_t depth = 0;

    if(SWAP(tree[0]) != FDT_BEGIN_NODE){
        PANIC("FDT tree is not treeing");
    }
    for(; offset<SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).STRUCTURE_SIZE)/uint.sizeof; offset++){
        switch(SWAP(tree[offset])){
            case FDT_END:
                goto leave;
            case FDT_END_NODE:
                depth--;
                if(depth == 0){
                    return;
                }
                for(int i = 0; i<depth; i++){
                    putchar('\t');
                }
                putstr("NODE_END");
                putchar('\n');
                break;
            case FDT_BEGIN_NODE:
                for(int i = 0; i<depth; i++){
                    putchar('\t');
                }
                putstr("NODE_START");
                putchar('\n');

                depth++;
                offset++;

                for(int i = 0; i<depth; i++){
                    putchar('\t');
                }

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
                for(int i = 0; i<depth; i++){
                    putchar('\t');
                }
                size_t nameoff = SWAP(tree[offset]);
                puts(&(str_holdings)[nameoff]);

                //this is the other thingy
                offset++;
                char *str = cast(char *)(&tree[offset]);

                if(length > 0 && !str[length - 1]){
                    for(int i = 0; i<depth; i++){
                        putchar('\t');
                    }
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

    for(; offset<SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).STRUCTURE_SIZE)/uint.sizeof; offset++){
    }

    return ret;
}

@system
PAIRS!(void *) fetch_memory_map(void *DEVICE_TREE_POINTER){
    uint *tree = cast(uint *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).structure_offset));
    char *str_holdings = cast(char *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).strings_offset));
    size_t offset = 0;
    size_t depth = 0;

    PAIRS!(void *) ret;
    ret.a = null;
    ret.b = null;
    
    for(; offset<SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).STRUCTURE_SIZE)/uint.sizeof; offset++){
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
                size_t length = strlen(s) + 1;
                if(depth == 2 && memcmp(s, cast(char *)"memory@", 7) == 0){
                   ret.a = &tree[offset - 1];
                }

                if(depth == 2 && strcmp(s, cast(char *)"reserved-memory") == 0){
                    ret.b = &tree[offset - 1];
                }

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

                //this is the other thingy
                offset++;
                char *str = cast(char *)(&tree[offset]);

                offset = offset + length/(uint.sizeof) + ((length%(uint.sizeof)) != 0) * 1;
                offset--;
                break;
            default:
                PANIC("Could not parse struct block");
        }
    }
    leave:
    putchar('\n');
    return ret;
}

PAIRS!(size_t) get_address_size_and_size_cells(void *DEVICE_TREE_POINTER){
    uint *tree = cast(uint *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).structure_offset));
    char *str_holdings = cast(char *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).strings_offset));

    PAIRS!(size_t) ret;
    size_t address_cells = 2;
    size_t size_cells = 1;

    size_t offset = 0;
    size_t depth = 0;

    if(SWAP(tree[0]) != FDT_BEGIN_NODE){
        PANIC("FDT tree is not treeing");
    }
    for(; offset<SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).STRUCTURE_SIZE)/uint.sizeof; offset++){
        switch(SWAP(tree[offset])){
            case FDT_END:
                goto leave;
            case FDT_END_NODE:
                depth--;
                if(depth == 0){
                    goto leave;
                }
                break;
            case FDT_BEGIN_NODE:
                depth++;
                offset++;

                char *s = cast(char *)(&tree[offset]);
                size_t length = strlen(s) + 1;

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

                offset++;
                if(depth == 1 && !strcmp(&str_holdings[nameoff], cast(char *)"#address-cells")){
                    address_cells = SWAP(tree[offset]); 
                }
                else if(depth == 1 && !strcmp(&str_holdings[nameoff], cast(char *)"#size-cells")){
                    size_cells = SWAP(tree[offset]);
                }
                else{
                    char *str = cast(char *)(&tree[offset]);

                    offset = offset + length/(uint.sizeof) + ((length%(uint.sizeof)) != 0) * 1;
                    offset--;
                }
                //this is the other thingy
                break;
            default:
                PANIC("Could not parse struct block");
        }
    }
    leave:
    ret.a = address_cells;
    ret.b = size_cells;
    return ret;
}

DYNAMIC_PAIR(void *, size_t) get_memory(void *DEVICE_TREE_POINTER, uint *NODE){
    uint *tree = cast(uint *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).structure_offset));

    char *str_holdings = cast(char *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).strings_offset));
    
    PAIRS!(size_t) root_cells_info = get_address_size_and_size_cells(DEVICE_TREE_POINTER);

    //FDT BEGIN NODE
    if(SWAP(NODE[offset]) != FDT_BEGIN_NODE){
        PANIC("Memory given wasn't valid!");
    }

    //expects memory@ or ddr@ or some variant
    offset = offset + 1;
    char *readable_name = cast(char *)(&NODE[offset]);
    size_t length = strlen(readable_name) + 1;

    
    offset = offset + length/(uint.sizeof) + ((length%(uint.sizeof)) != 0) * 1;

    //FDT_PROP
    if(SWAP(NODE[offset]) != FDT_PROP){
        PANIC("Faulty memory block was given by fdt drivers");
    }

    //length
    offset++;
    length = SWAP(NODE[offset]);
    
    offset++;

    char* nameoff = &str_holdings[SWAP(NODE[offset])];

    offset++;
    char *desc = cast(char *)(&NODE[offset]);
    offset = offset + length/(uint.sizeof) + ((length%(uint.sizeof)) != 0) * 1;

    //check
    bool valid_modern = memcmp(nameoff, cast(char *)"device_type", 11) == 0 && memcmp(desc, cast(char *)"memory", 6) == 0;
    bool valid_other = memcmp(readable_name, cast(char *)"memory@", 7) == 0
    if(!(valid_modern || valid_other)){
        PANIC("Faulty parameter given");
    }

    //even though there may be multiple memory segments,
    //the kernel will only take the first one that has sufficient memory usage


}
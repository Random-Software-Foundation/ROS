//lowkey... most of these are useless LOL.
//I might write kfdt for stage 2 kernel.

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

extern struct FTD_RESMEM_ENTRY_SEGMENT{
    ulong address;
    ulong size;
}

/*
    This subroutine prints a device tree given a pointer to the start of a flattened device tree pointer
*/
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

/*
    This subroutine prints the contents of a subset of the flattened device tree on the same level
    Does not go up a level in order to go down again. It is local

    Prerequisite: given TREE pointer must point to the start of a subnode, (the FDT_BEGIN_NODE) flag 
*/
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

/*
    lowkey... it does nothing
*/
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

/*
    Given a device tree, it returns both the pointers to the start of:
        /memory
        /reserved-memory
*/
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

/*
    Given a device tree, it returns:
        #address-size
        #cell-size
    numbers
*/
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

/*
    Given a device tree, it returns:
        a pointer to the physical address:
            Points to the region of ram where it fits the heap requirements of the kernel
*/
DYNAMIC_PAIR!(void *, size_t) get_memory(void *DEVICE_TREE_POINTER, uint *NODE){
    uint *tree = cast(uint *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).structure_offset));

    char *str_holdings = cast(char *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).strings_offset));
    
    PAIRS!(size_t) root_cells_info = get_address_size_and_size_cells(DEVICE_TREE_POINTER);
    size_t address_size = root_cells_info.a;
    size_t cell_size = root_cells_info.b; 

    size_t offset = 0; 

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

    offset++;

    //length
    length = SWAP(NODE[offset]);
    
    offset++;

    char* nameoff = &str_holdings[SWAP(NODE[offset])];

    offset++;
    char *desc = cast(char *)(&NODE[offset]);
    offset = offset + length/(uint.sizeof) + ((length%(uint.sizeof)) != 0) * 1;

    //check
    bool valid_modern = memcmp(nameoff, cast(char *)"device_type", 11) == 0 && memcmp(desc, cast(char *)"memory", 6) == 0;
    bool valid_other = memcmp(readable_name, cast(char *)"memory@", 7) == 0;
    if(!(valid_modern || valid_other)){
        PANIC("Fualty memory node given (or maybe you didnt give a node at all??");
    }

    if(SWAP(NODE[offset]) != FDT_PROP){
        PANIC("Alright bro who stole my /memory 's second property");
    }

    offset++;
    length = SWAP(NODE[offset]);

    offset++;
    nameoff = &str_holdings[SWAP(NODE[offset])];

    if(strcmp(nameoff, cast(char *)"reg")){
        PANIC("No register given in /memory.");
    }

    offset++;

    //even though there may be multiple memory segments,
    //the kernel will only take the first one that has sufficient memory usage

    size_t minimum_size = 614400; //this mimicks the minix's total data structure size. I'm just too lazy to preallocate everything.

    length = length /4; //I PRAY ON EVERYTHING THIS WORKS;
    length = length /(address_size + cell_size); //I AM ALSO PRAYING THIS WORKS

    void *candidate = null;
    size_t candidate_size = 0;
    
    //I have no faith in the two equations I wrote
    //I am basically using my past assembly knowledge to VIBECODE the ENTIRE thing
    //      using the chat gpt in my head
    for(int i = 0; i < length; i++){
        ulong temp;
        ulong temp_size;
        for(int a = 0; a < address_size; a++){
            temp = temp << 32;
            temp = temp + SWAP(NODE[offset + (address_size + cell_size) * (i) + a]);
        }
        for(int c = 0; c < cell_size; c++){
            temp_size = temp_size << 32;
            temp_size = temp_size + SWAP(NODE[offset + (address_size + cell_size) * (i) + address_size + c]);
        }

        if(temp_size >= minimum_size){
            candidate = cast(void *)(cast(size_t)temp);
            candidate_size = cast(size_t)temp_size;
            break;
        }
    }

    DYNAMIC_PAIR!(void *, size_t) ret;
    ret.a = candidate;
    ret.b = candidate_size;

    return ret;

    //walahi im never doing this again. But I need to get the restricted memory map; 
}

/*
    Given a device tree, it returns:
        a pointer to the first two numbers of reserved memory offset in the FTD header
*/
FTD_RESMEM_ENTRY_SEGMENT *get_legacy_memory(void *DEVICE_TREE_POINTER){
    ubyte* base = cast(ubyte *)DEVICE_TREE_POINTER;
    size_t offset = SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).res_mem_offset);
    FTD_RESMEM_ENTRY_SEGMENT *ret = cast(FTD_RESMEM_ENTRY_SEGMENT *)(cast(size_t)base + offset);
    return ret;
}


/*
    A derrivation of get_memory, returns:
        a pointer to the a pointer to a pair: (base address, offset): size_t, size_t 
            that describes the region of ram that is free
*/
void *get_memory(void *DEVICE_TREE_POINTER, uint *NODE){
    uint *tree = cast(uint *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).structure_offset));

    char *str_holdings = cast(char *)(cast(ubyte*)(DEVICE_TREE_POINTER)+ SWAP((cast(FTB_HEADER *)DEVICE_TREE_POINTER).strings_offset));
    
    PAIRS!(size_t) root_cells_info = get_address_size_and_size_cells(DEVICE_TREE_POINTER);
    size_t address_size = root_cells_info.a;
    size_t cell_size = root_cells_info.b; 

    size_t offset = 0; 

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

    offset++;

    //length
    length = SWAP(NODE[offset]);
    
    offset++;

    char* nameoff = &str_holdings[SWAP(NODE[offset])];

    offset++;
    char *desc = cast(char *)(&NODE[offset]);
    offset = offset + length/(uint.sizeof) + ((length%(uint.sizeof)) != 0) * 1;

    //check
    bool valid_modern = memcmp(nameoff, cast(char *)"device_type", 11) == 0 && memcmp(desc, cast(char *)"memory", 6) == 0;
    bool valid_other = memcmp(readable_name, cast(char *)"memory@", 7) == 0;
    if(!(valid_modern || valid_other)){
        PANIC("Fualty memory node given (or maybe you didnt give a node at all??");
    }

    if(SWAP(NODE[offset]) != FDT_PROP){
        PANIC("Alright bro who stole my /memory 's second property");
    }

    offset++;
    length = SWAP(NODE[offset]);

    offset++;
    nameoff = &str_holdings[SWAP(NODE[offset])];

    if(strcmp(nameoff, cast(char *)"reg")){
        PANIC("No register given in /memory.");
    }

    offset++;

    return cast(void *)(&NODE[offset]);
}
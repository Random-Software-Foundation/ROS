/*
    Notes: (Mainly for me, im lowkey fried)

    FDT struct nodes look like this conceptually

    <- no FDT start symbol, starts with FDT_BEGIN_NODE
    FDT_BEGIN_NODE
        node name (null terminated, padded to be in 4s)
        FDT_NODE_PROP
            PROPERTY_LENGTH
            PROPERTY_NAME_OFFSET
            PROPERTY_VALUES (padded to be in 4s)
        //maybe more property nodes

        FDT_BEGIN_NODE <- child nodes here
            ...
        FDT_END_NODE

    FDT_END_NODE
    FDT_END <- this is the end of the entire tree
*/

module kfdt;

import cstdlib;
import dstdlib;
import kstdlib;
import video;

extern(C):
@nogc:
nothrow:
@live:

enum uint FDT_BEGIN_NODE = 0x00000001;
enum uint FDT_END_NODE   = 0x00000002;
enum uint FDT_PROP       = 0x00000003;
enum uint FDT_NOP        = 0x00000004;
enum uint FDT_END        = 0x00000009;

struct FDT_HEADER{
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

    @nogc
    nothrow
    @system
    void verify(){
        if(MAGIC != 0xEDFE0DD0){
            PANIC("Invalid DEVICE TREE HEADER given");
        }
        return;
    }
}

struct FDT_PROPERTY{
    extern(C):
    @nogc:
    nothrow:
    @live:

    uint token; //should be property
    uint length;
    uint nameoff;
    uint otherstuff;

    @trusted
    bool is_property(){
        return SWAP(token) == FDT_PROP;
    }

    @trusted
    uint get_length(){
        return SWAP(length);
    }

    @trusted
    void *get_name(){
        return cast(void *)(cast(size_t)FDT_STRING + SWAP(nameoff));
    }

    @trusted
    ubyte *get_data(){
        return cast(ubyte *)&otherstuff;
    }
}

//These are global variables.
//They are here because I only want to implement them once
//and probably need to be continuously modified over and over again
extern(C) __gshared void *FDT_START;
extern(C) __gshared void *FDT_STRUCT;
extern(C) __gshared void *FDT_STRING;
extern(C) __gshared void *FDT_OFF_MEM_RSVMAP;
extern(C) __gshared void *FDT_ENDS; //added an S because of variable conflict.

extern(C) __gshared size_t address_cells;
extern(C) __gshared size_t size_cells;
extern(C) __gshared char* model;
extern(C) __gshared char* compatible;

extern(C) __gshared size_t num_rsvpmap_entries;

//todo: make this thread local
extern(C) __gshared uint *fdt_pointer;

@trusted
void init_fdt(FDT_HEADER *entry){
    entry.verify();

    FDT_START           = cast(void *)           entry;
    FDT_STRUCT          = cast(void *)           (cast(ubyte *)entry + SWAP(entry.structure_offset));
    FDT_STRING          = cast(void *)           (cast(ubyte *)entry + SWAP(entry.strings_offset));
    FDT_OFF_MEM_RSVMAP  = cast(void *)           (cast(ubyte *)entry + SWAP(entry.res_mem_offset));
    //not obvious, but this points to the byte AFTER the FDT
    FDT_ENDS            = cast(void *)           (cast(ubyte *)entry + SWAP(entry.SIZE) + 1);

    fdt_pointer = cast(uint *)FDT_START;

    putstr("Finished initializing FDT\n");
    
    fdt_sanity();
/*
    bool set_memory = fill_usable_memory();
    if(!set_memory){
        PANIC("Could not fill fdt_memory\n");
    }
*/  
    putstr("Getting FDT ROOT metadata\n");

    address_cells = get_address_cells();
    size_cells = get_size_cells();
    model = null; 
    compatible = null;

    putstr("Filling memory slots\n");

    bool status = fill_rsvmap();
    if(!status){
        PANIC("Invalid reserved memory offset block");
    }

    if(!get_struct_memory()){
        PANIC("Could not process /memory");
    }

    if(!fill_rsvmap()){
        PANIC("Could not process reserved memory offset block");
    }

    if(!get_struct_reserved_memory()){
        PANIC("Could not process /reserved-memory");
    }

    return;
}

/*

    ROOT ACCESSING FUNCTIONS
    does not modify fdt_pointer

*/

size_t get_address_cells(){
    uint* temporary = cast(uint *)FDT_STRUCT;
    
    size_t address_cells = 2;

    //root properties starts at offset 2
    bool found = false;
    size_t offset = 2;

    for(; (SWAP(temporary[offset])) != FDT_BEGIN_NODE; offset++){
        if(SWAP(temporary[offset]) == FDT_PROP){
            FDT_PROPERTY *prop = cast(FDT_PROPERTY *)(&temporary[offset]);
            if(strcmp(prop.get_name(), cast(char *)"#address-cells") == 0){
                address_cells = SWAP(*(cast(uint *)(prop.get_data())));
                found = true;
                goto leave;
            }

            size_t stuff = prop.get_length;
            stuff = 3 + (stuff / 4) +  (stuff%4 == 0 ? 0 : 1);
            offset = offset + stuff;
            offset--;
        }
    }

    leave:
    if(found == false){
        PANIC("Could not find #address-cells in ftd root during initalization");
    }

    return address_cells;
}

size_t get_size_cells(){
    uint* temporary = cast(uint *)FDT_STRUCT;
    
    size_t size_cells = 2;

    //root properties starts at offset 2
    bool found = false;
    size_t offset = 2;

    for(; (SWAP(temporary[offset])) != FDT_BEGIN_NODE; offset++){
        if(SWAP(temporary[offset]) == FDT_PROP){
            FDT_PROPERTY *prop = cast(FDT_PROPERTY *)(&temporary[offset]);
            if(strcmp(prop.get_name(), cast(char *)"#size-cells") == 0){
                size_cells = SWAP(*(cast(uint *)(prop.get_data())));
                found = true;
                goto leave;
            }

            size_t stuff = prop.get_length;
            stuff = 3 + (stuff / 4) + (stuff%4 == 0 ? 0 : 1);
            offset = offset + stuff;
            offset--;
        }
    }

    leave:
    if(found == false){
        PANIC("Could not find #size-cells in ftd root during initalization");
    }

    return size_cells;
}

/*

    BASIC PROPERTY ACCESSING FUNCTIONS

*/

//literally what it looks like: get the start of FDT_START;
@trusted
size_t get_fdt_start(){
    return cast(size_t) FDT_START;
}

//Not very obvious: get the address of the byte directly after the FDT 
//  (gets the address of the byte after the FDT)
@trusted
size_t get_fdt_end(){
    return cast(size_t) FDT_ENDS;
}

@trusted
void *get_fdt_struct(){
    return FDT_STRUCT;
}

@trusted
void *get_fdt_strings(){
    return FDT_STRING;
}

@trusted
void *get_fdt_legacy_reserved_memory(){
    return FDT_OFF_MEM_RSVMAP;
}

@trusted
size_t get_fdt_size(){
    return cast(size_t)FDT_ENDS - cast(size_t)FDT_START;
}

//Checks if the FDT was set up properly
//this is a basic sanity check. Someone who is more familiar with fdt trees can rewrite this if they want.
@trusted
void fdt_sanity(){
    putstr("Checking FDT layout\n");
    uint* temporary = cast(uint *)FDT_START;
    uint* tree = cast(uint *)FDT_STRUCT;

    putchar('.');
    //if 0 - 10, FDT_ENDS points to 11, 11 - 0 = 11, which is correct
    if((cast(size_t)FDT_ENDS - 1) - cast(size_t)FDT_START != SWAP((cast(FDT_HEADER *)FDT_START).SIZE)){
        PANIC("Invalid FTD header has an invalid size\n");
    }

    putchar('.');
    if(SWAP(tree[0]) != FDT_BEGIN_NODE){
        PANIC("Invalid FDT header does not begin on FDT start\n");
    }

    putchar('.');
    if(SWAP(tree[1]) != 0){
        PANIC("Invalid FDT header is not null on root name\n");
    }

    putchar('.');
    if(address_cells > 4){
        PANIC("FDT header's #address-cells paramter is larger than 4 cells");
    }

    putchar('.');
    if(size_cells > 2){
        PANIC("FDT header's #size-cells paramter is larger than 2 cells");
    }

    putstr("FDT looks fine :)\n");

    return;
}

/*
    first time trying out anti-gravity
    co-author (code-reviewer): Gemini 4 Hydrogen (High settings)
*/
@trusted
bool get_struct_memory(){
    size_t depth = 0;
    size_t offset = 0;
    uint *ptr = cast(uint *)FDT_STRUCT;

    size_t ac = address_cells;
    size_t sc = size_cells;

    ulong *save = cast(ulong *)&_fdt_memory_start;
    size_t entry_count = 0;

    bool in_memory_node = false;

    //no increment to keep things explicit
    while(SWAP(ptr[offset]) != FDT_END){
        switch(SWAP(ptr[offset])){
            case FDT_BEGIN_NODE:
                depth++;
                offset++;

                size_t node_string = strlen(cast(char *)&ptr[offset]) + 1; //my strlen does not capture null terminator
                offset = offset + (node_string%4 == 0 ? (node_string/4) : ((node_string/4) + 1));
                break;
            case FDT_PROP:
                FDT_PROPERTY *temp = cast(FDT_PROPERTY *)&ptr[offset];
                size_t smth = temp.get_length();
                smth = smth/4 + (smth%4 == 0 ? 0 : 1); //next property (hopefully)
                smth = smth + 3;

                if(depth != 2){
                    goto quit_prop_handling;
                }

                if(strcmp(temp.get_name(), cast(char *)"device_type") == 0 && strcmp(temp.get_data(), cast(char *)"memory") == 0){
                    in_memory_node = true;
                    goto quit_prop_handling;
                }
                
                if(!in_memory_node){
                    goto quit_prop_handling;
                }

                if(strcmp(temp.get_name(), cast(char *)"reg") == 0){
                    //check
                    if(temp.get_length() %((sc + ac) * 4) != 0){
                        return false;
                    }

                        //get the data
                    ubyte *d = temp.get_data();
                    for(int t = 0; t < temp.get_length()/((sc + ac) * 4); t++){
                        ulong a = 0;
                        for(int i = 0; i < (ac * 4); i++){
                            a = (a << 8) + (cast(ulong)(d[i])); //let overflow
                        }
                        ulong c; 
                        for(int i = 0; i< (sc * 4); i++){
                            c = (c << 8) + cast(ulong)((d[(ac * 4) + i]));
                        }
                    
                        if(entry_count >= kstdlib.memory_region_entry_count){
                            return true;
                        }

                        //store data
                        save[2 * entry_count] = a;
                        save[2 * entry_count + 1] = c;
                        entry_count++;
                        d = d + (sc + ac)*4;
                    }
                    goto quit_prop_handling;
                }

                quit_prop_handling:
                offset = offset + smth;
                break;

            case FDT_END_NODE:
                depth--;

                if(depth == 1){
                    in_memory_node = false;
                }

                offset++;
                break;
            
            case FDT_END:
                goto leave;
                break;

            case FDT_NOP:
                offset++;
                break;

            default:
                offset++;
                break;
        }
    }

    leave:
    return true;
}

/*
    Coauthor (code reviewer): Gemini 4 Hydrogen (Higher)
*/
@trusted
bool get_struct_reserved_memory(){
    size_t depth = 0;
    size_t offset = 0;
    uint *ptr = cast(uint *)FDT_STRUCT;

    size_t ac = 0;
    size_t sc = 0;

    ulong *save = cast(ulong *)&_fdt_reserved_memory_start;
    size_t entry_count = 0;

    bool in_reserved_memory_node = false;

    //no increment to keep things explicit
    while(SWAP(ptr[offset]) != FDT_END){
        switch(SWAP(ptr[offset])){
            case FDT_BEGIN_NODE:
                depth++;
                offset++;

                if(depth == 2){
                    if(strcmp(cast(char *)&ptr[offset], cast(char *)"reserved-memory") == 0){
                        in_reserved_memory_node = true;
                    }
                }

                size_t node_string = strlen(cast(char *)&ptr[offset]) + 1; //my strlen does not capture null terminator
                offset = offset + (node_string%4 == 0 ? (node_string/4) : ((node_string/4) + 1));
                break;
            case FDT_PROP:
                FDT_PROPERTY *temp = cast(FDT_PROPERTY *)&ptr[offset];
                size_t smth = temp.get_length();
                smth = smth/4 + (smth%4 == 0 ? 0 : 1); //next property (hopefully)
                smth = smth + 3;

                if(!in_reserved_memory_node){
                    goto quit_prop_handling;
                }

                if(depth == 2){
                    if(strcmp(temp.get_name(), cast(char *)"#address-cells") == 0){
                        ac = SWAP(*cast(uint *)temp.get_data());
                    }
                    else if(strcmp(temp.get_name(), cast(char *)"#size-cells") == 0){
                        sc = SWAP(*cast(uint *)temp.get_data());
                    }
                    goto quit_prop_handling;
                }

                if(depth != 3){
                    goto quit_prop_handling; 
                }

                if(strcmp(temp.get_name(), cast(char *)"reg") == 0){
                    //check
                    if(ac == 0 || sc == 0 || temp.get_length() %((sc + ac) * 4) != 0){
                        return false;
                    }

                    //get the data
                    ubyte *d = temp.get_data();
                    for(int t = 0; t < temp.get_length()/((sc + ac) * 4); t++){
                        ulong a = 0;
                        for(int i = 0; i < (ac * 4); i++){
                            a = (a << 8) + (cast(ulong)(d[i])); //let overflow
                        }
                        ulong c; 
                        for(int i = 0; i< (sc * 4); i++){
                            c = (c << 8) + cast(ulong)((d[(ac * 4) + i]));
                        }
                    
                        if(entry_count >= kstdlib.memory_region_entry_count){
                            return true;
                        }

                        //store data
                        save[2 * entry_count] = a;
                        save[2 * entry_count + 1] = c;
                        entry_count++;
                        d = d + (sc + ac)*4;
                    }
                    goto quit_prop_handling;
                }

                quit_prop_handling:
                offset = offset + smth;
                break;

            case FDT_END_NODE:
                depth--;

                if(depth == 1){
                    in_reserved_memory_node = false;
                }

                offset++;
                break;
            
            case FDT_END:
                goto leave;
                break;

            case FDT_NOP:
                offset++;
                break;

            default:
                offset++;
                break;
        }
    }

    leave:
    return true;
}

@trusted
bool fill_rsvmap(){
    ulong* ptr = cast(ulong *)FDT_OFF_MEM_RSVMAP;
    size_t offset = 0;
    num_rsvpmap_entries = 0;
    bool exit = false;
    for(;!exit && num_rsvpmap_entries < kstdlib.memory_region_entry_count && (&(ptr[offset]) < cast(void *)(cast(uintptr_t)FDT_ENDS & -16)); num_rsvpmap_entries++){
        ulong region = (SWAP(ptr[offset]));
        offset++;
        ulong size = (SWAP(ptr[offset]));
        offset++;

        if(region == 0 && size == 0){
            break;
        }
        else{
            (cast(ulong *)&(_fdt_memory_offset_start))[2*num_rsvpmap_entries]       = region;
            (cast(ulong *)&(_fdt_memory_offset_start))[2*num_rsvpmap_entries + 1]   = size;
        }
    }

    if(!(&(ptr[offset]) <= cast(void *)(cast(uintptr_t)FDT_ENDS & -16))){
        return false;
    }

    return true;
}

//get memory regions
void print_memory_regions(){
    DYNAMIC_PAIR!(ulong, ulong) *ptr = cast(DYNAMIC_PAIR!(ulong, ulong) *)&_fdt_memory_start;
    for( size_t offset = 0; offset < kfdt.memory_region_entry_count && (ptr[offset].a != 0 && ptr[offset].b != 0); offset++){
        println(cast(uintptr_t)(ptr[offset].a), " ~ ", cast(uintptr_t)(ptr[offset].b));
    }
    return;
}

void print_reserved_memory_regions(){
    DYNAMIC_PAIR!(ulong, ulong) *ptr = cast(DYNAMIC_PAIR!(ulong, ulong) *)&_fdt_reserved_memory_start;
    for( size_t offset = 0; offset < kfdt.memory_region_entry_count && (ptr[offset].a != 0 && ptr[offset].b != 0); offset++){
        println(cast(uintptr_t)(ptr[offset].a), " ~ ",cast(uintptr_t)(ptr[offset].a) + cast(uintptr_t)(ptr[offset].b));
    }

    ptr = cast(DYNAMIC_PAIR!(ulong, ulong) *)&_fdt_memory_offset_start;
    for( size_t offset = 0; offset < kfdt.memory_region_entry_count && (ptr[offset].a != 0 && ptr[offset].b != 0); offset++){
        println(cast(uintptr_t)(ptr[offset].a), " ~ ",cast(uintptr_t)(ptr[offset].a) + cast(uintptr_t)(ptr[offset].b)); 
    }

    return;
}

/*
    the super unsigma function.
*/
@trusted
void *unflatten(){
    return null;
} 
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
    
    fdt_sanity();

    size_t ac = get_address_cells();
    size_t sc = get_size_cells();
    char * md = get_device_model(); 
    char * cp = get_model_compatibles();

    return;
}

/*

    ROOT ACCESSING FUNCTIONS
    does not modify fdt_pointer

*/

size_t get_address_cells(){
    uint* temporary = cast(uint *)FDT_START;
    
    size_t address_cells = 1;

    //root properties starts at offset 2
    bool found = false;
    size_t offset = 2;

    for(; (cast(uint *)temporary)[offset] != FDT_BEGIN_NODE; offset++){
        if(SWAP(temporary[offset]) == FDT_PROP){
            offset++;
            size_t length = SWAP(temporary[offset]);
            
            offset++;
            size_t nameoff = SWAP(temporary[offset]);

            if(!strcmp(&(cast(char *)FDT_STRING)[nameoff], cast(char *)"#address-cells")){
                found = true;
                offset++;
                address_cells = temporary[offset + 1];
                goto leave;
            }
            else{
                offset = offset + (length / 4) + (length%4 > 0) * 1;
                offset--;
            }
        }
    }

    leave:
    if(found == false){
        PANIC("Could not find #address-cells in ftd root during initalization");
    }

    return address_cells;
}

size_t get_size_cells(){
    uint* temporary = cast(uint *)FDT_START;
    
    size_t size_cells = 1;

    //root properties starts at offset 2
    bool found = false;
    size_t offset = 2;

    for(; (cast(uint *)temporary)[offset] != FDT_BEGIN_NODE; offset++){
        if(SWAP(temporary[offset]) == FDT_PROP){
            offset++;
            size_t length = SWAP(temporary[offset]);
            
            offset++;
            size_t nameoff = SWAP(temporary[offset]);

            if(!strcmp(&(cast(char *)FDT_STRING)[nameoff], cast(char *)"#size-cells")){
                found = true;
                offset++;
                size_cells = temporary[offset + 1];
                goto leave;
            }
            else{
                offset = offset + (length / 4) + (length%4 > 0) * 1;
                offset--;
            }
        }
    }

    leave:
    if(found == false){
        PANIC("Could not find #size-cells in ftd root during initalization");
    }

    return size_cells;
}

char *get_device_model(){
    uint* temporary = cast(uint *)FDT_START;
    
    char *model_name = null;

    //root properties starts at offset 2
    bool found = false;
    size_t offset = 2;

    for(; (cast(uint *)temporary)[offset] != FDT_BEGIN_NODE; offset++){
        if(SWAP(temporary[offset]) == FDT_PROP){
            offset++;
            size_t length = SWAP(temporary[offset]);
            
            offset++;
            size_t nameoff = SWAP(temporary[offset]);

            if(!strcmp(&(cast(char *)FDT_STRING)[nameoff], cast(char *)"model")){
                found = true;
                offset++;
                model_name = cast(char *)(&(temporary)[offset + 1]);
                goto leave;
            }
            
            offset = offset + (length / 4) + (length%4 > 0) * 1;
            offset--;
        }
    }

    leave:
    if(found == false){
        PANIC("Could not find model name in ftd root during initalization");
    }

    return model_name;
}

char *get_model_compatibles(){
    uint* temporary = cast(uint *)FDT_START;
    
    char *compatible = null;

    //root properties starts at offset 2
    bool found = false;
    size_t offset = 2;

    for(; (cast(uint *)temporary)[offset] != FDT_BEGIN_NODE; offset++){
        if(SWAP(temporary[offset]) == FDT_PROP){
            offset++;
            size_t length = SWAP(temporary[offset]);
            
            offset++;
            size_t nameoff = SWAP(temporary[offset]);

            if(!strcmp(&(cast(char *)FDT_STRING)[nameoff], cast(char *)"compatible")){
                found = true;
                offset++;
                compatible = cast(char *)(&(temporary)[offset + 1]);
                goto leave;
            }
            
            offset = offset + (length / 4) + (length%4 > 0) * 1;
            offset--;
        }
    }

    leave:
    if(found == false){
        PANIC("Could not find compatible string in ftd root during initalization");
    }

    return compatible;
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
    uint* temporary = cast(uint *)FDT_START;

    if(cast(size_t)FDT_ENDS - cast(size_t)FDT_START != SWAP((cast(FDT_HEADER *)FDT_START).SIZE) + 1){
        PANIC("Invalid FTD header has an invalid size\n");
    }

    if(SWAP(temporary[0]) != FDT_BEGIN_NODE){
        PANIC("Invalid FDT header does not begin on FDT start\n");
    }

    if(SWAP(temporary[1]) != 0){
        PANIC("Invalid FDT header is not null on root name\n");
    }

    if(SWAP(*(cast(uint *)(cast(ubyte *)FDT_ENDS - 4))) != FDT_END){
        PANIC("FTD header does not end in FTD_END\n");
    }

    return;
}

/*
    Gets /memory
*/
void *get_fdt_memory(){
    return null;
}

/*
    Gets off_mem_rsvmap
*/
void *get_fdt_rsvmap(){
    return null;
}

/*
    Gets /reserved-memory
*/
void *get_fdt_reserved_memory(){
    return null;
}


/*
    the super unsigma function.
*/
@trusted
void *unflatten(){
    return null;
} 
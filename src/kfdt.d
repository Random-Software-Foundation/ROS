module kfdt;

import cstdlib;
import dstdlib;
import kstdlib;

extern(C):
@nogc:
nothrow:

enum uint FDT_BEGIN_NODE = 0x00000001;
enum uint FDT_END_NODE   = 0x00000002;
enum uint FDT_PROP       = 0x00000003;
enum uint FDT_NOP        = 0x00000004;
enum uint FDT_END        = 0x00000009;

extern(C):

extern(C) struct FDT_HEADER{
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

extern(C) __gshared void *FDT_START;
extern(C) __gshared void *FDT_STRUCT;
extern(C) __gshared void *FDT_STRING;
extern(C) __gshared void *FDT_OFF_MEM_RSVMAP;
extern(C) __gshared void *FDT_ENDS; //added an S because of variable conflict. FUCK

@trusted
void init_fdt(FDT_HEADER *entry){
    entry.verify();

    FDT_START = cast(void *)entry;
    FDT_STRUCT = cast(void *)(cast(ubyte *)entry + SWAP(entry.structure_offset));
    FDT_STRING = cast(void *)((cast(ubyte *)entry) + SWAP(entry.strings_offset));
    FDT_OFF_MEM_RSVMAP = cast(void *)(cast(ubyte *)entry + SWAP(entry.res_mem_offset));
    FDT_ENDS = cast(void *)(cast(ubyte *)entry + SWAP(entry.SIZE) + 1);
    
    fdt_sanity();

    return;
}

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
    return FDT_ENDS - FDT_START;
}

//Checks if the FDT was set up properly
@trusted
void fdt_sanity(){
    if(FDT_ENDS - FDT_START != (cast(FDT_HEADER *)FDT_START).SIZE + 1){
        PANIC("Invalid FDT header given during boot.");
    }
    return;
}
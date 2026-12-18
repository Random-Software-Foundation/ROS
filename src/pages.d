module pages;

import fdt;
import cstdlib;
import dstdlib;
import kstdlib;

extern(C):
@trusted:
@nogc:
nothrow:
@live:


__gshared const size_t page_count = 0x20;
__gshared ubyte _kernel_start;

bool init_paging(FTB_HEADER *header){
    //lessgoooo
    
    void *memory;
    void *reserved_memory;
    FTD_RESMEM_ENTRY_SEGMENT* legacy_reserved_memory;

    {
        PAIRS!(void *) type_shi = fetch_memory_map(cast(void *)header);
        memory = type_shi.a;
        reserved_memory = type_shi.b;

        legacy_reserved_memory = get_legacy_memory(void *DEVICE_TREE_POINTER);
    }
    
    //nevermind I still have to make a walker
    {

    }

    return true;
}


//in our bitmap, we will enforce that the page table is in reverse big endian. 
//That means that each bit essentially from the left represents an offset relative to its offset in code
size_t find_free_page(ubyte *bitmap){
    size_t cycles;
    size_t offset;

    size_t address = 0;
    for(, cycles < (page_count * 4096); cycles++){
        //if byte in bitmap isnt full
        if(bitmap[cycles] == 0xFF){
            goto proceed;
        }
        
        for(int i = 7; i >= 0; i--){
            if(bitmap[cycles] >> i & 0b00000001 == 0){
                offset = cycles * 8 - 1; //right? because 8 * 4 = 32, but the bit is 31.
                offset = offset + (8 - i); //this should be fine. on the first bit, the number is 32, which is what we want

                ubyte temp = 1;
                temp = temp << i;

                bitmap[cycles] = bitmap[cycles] | temp;

                goto cont;
            }
        }
        
        proceed:
    }

    cont:
        offset = offset * 4096;
        address = (cast(size_t)(&_kernel_start)) + offset;
    return address;
}
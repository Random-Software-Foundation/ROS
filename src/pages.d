module pages;

import kfdt;
import cstdlib;
import dstdlib;
import kstdlib;

extern(C):
@trusted:
@nogc:
nothrow:
@live:

//page information, borrowed from Operating Systems In 1000 Lines
enum uint SATP_SV32 = 1u << 31;
enum uint PAGE_V = 1u << 0; //valid bit
enum uint PAGE_R = 1u << 1; //let page be readable
enum uint PAGE_W = 1u << 2; //let page be writable
enum uint PAGE_X = 1u << 3; //let page be executable
enum uint PAGE_U = 1u << 4; //user accessable : probably not used here

__gshared size_t page_count = 0;
__gshared ubyte _kernel_start;

__gshared ubyte[131072] pages; //this SHOULD be in .bss?
__gshared const size_t page_table_entry_count = 1024;

public struct PAGE_TABLE{
    extern(C):
    @nogc:
    nothrow:
    @trusted:
    @live:

    private:
        uint first;
    public:
        uint get_index(size_t index){
            assert(index < page_table_entry_count);
            return (&first)[index];
        }
        void set_index(size_t index, uint number){
            assert(index < page_table_entry_count);
            (&first)[index] = number;
            return;
        }
        void unmap_boot(){
            return;
        }
}

void init_paging(void *DTP_PHYSICAL_ADDRESS){
    //feels amazing to have memory safe code
    memset(cast(ubyte *)&pages, 0xFF, pages.length); 

    //read the _fdt_memory_start in order to figure out how much pages to validate
    {
        ulong *place = cast(ulong*)(&_fdt_memory_start);
        for(size_t pair = 0; pair < memory_region_entry_count/2 && (place[2*pair] != 0 || place[2*pair + 1] != 0); pair++){
            //find that piece of memory
            uint ptr = (cast(uint)place[2*pair]);
            size_t num_pages = cast(uint)place[2*pair + 1];
            num_pages = (num_pages / 4096) + (num_pages % 4096 == 0 ? 0 : 1);
            ptr = (ptr >> 12);

            //find the location of the start
            size_t offset = cast(size_t)(ptr / 8);
            size_t within = cast(size_t)(ptr % 8);

            //i think I'm larping lmao
            for(int i = 0; i < num_pages; i++){
                ubyte section = pages[offset];
                section = cast(ubyte)(~((~section) | (1u << (7 - within))));
                
                pages[offset] = section;
                
                within++;
                offset = offset + (within == 8 ? 1 : 0);
                within = (within == 8 ? 0 : within);
            }
        }   
    }

    //make the kernel invalidate itself on the map
    {
        uintptr_t kernel_start = cast(uintptr_t)&_boot_code_start;
        size_t size = cast(size_t)&_kernel_size;

        uintptr_t ptr = (kernel_start >> 12);
        size_t num_pages = (size / 4096) + (size % 4096 == 0 ? 0 : 1);

        size_t offset = cast(size_t)(ptr / 8);
        size_t within = cast(size_t)(ptr % 8);

        for(int i = 0; i < num_pages; i++){
            ubyte section = pages[offset];
            section = cast(ubyte)(section | (1u << (7 - within)));
            pages[offset] = section;

            within++;
            offset = offset + (within == 8 ? 1 : 0);
            within = (within % 8);
        }
    }

    //invalidate the FDT
    {
        uintptr_t ptr = (cast(uintptr_t)DTP_PHYSICAL_ADDRESS) >> 12;
        //line fixed by Gemini Helium: math was off by 1 whole page
        size_t num_pages = ((cast(uintptr_t)get_fdt_end() + 4095u) & ~4095u) - (cast(uintptr_t)get_fdt_start() & ~4095u);
        num_pages = num_pages / 4096;

        size_t offset = cast(size_t)(ptr / 8);
        size_t within = cast(size_t)(ptr % 8);

        for(int i = 0; i < num_pages; i++){
            ubyte section = pages[offset];
            section = cast(ubyte)(section | (1u << (7 - within)));
            pages[offset] = section;

            within++;
            offset = offset + (within == 8 ? 1 : 0);
            within = (within % 8);
        }
    }

    //read the _fdt_reserved_memory in order to figure out how much pages to validate
    {
        ulong *place = cast(ulong*)(&_fdt_reserved_memory_start);
        for(size_t pair = 0; pair < memory_region_entry_count/2 && (place[2*pair] != 0 || place[2*pair + 1] != 0); pair++){
            //find that piece of memory
            uint ptr = (cast(uint)place[2*pair]);
            size_t num_pages = cast(uint)place[2*pair + 1];
            num_pages = (num_pages / 4096) + (num_pages % 4096 == 0 ? 0 : 1);
            ptr = (ptr >> 12);

            //find the location of the start
            size_t offset = cast(size_t)(ptr / 8);
            size_t within = cast(size_t)(ptr % 8);

            //i think I'm larping lmao
            for(int i = 0; i < num_pages; i++){
                ubyte section = pages[offset];
                section = cast(ubyte)(section | (1u << (7 - within)));
                
                pages[offset] = section;
                
                within++;
                offset = offset + (within == 8 ? 1 : 0);
                within = (within == 8 ? 0 : within);
            }
        }   
    }

    //read the _fdt_reserved_memory_block in order to figure out how much pages to validate
    {
        ulong *place = cast(ulong*)(&_fdt_memory_offset_start);
        for(size_t pair = 0; pair < memory_region_entry_count/2 && (place[2*pair] != 0 || place[2*pair + 1] != 0); pair++){
            uint ptr = (cast(uint)place[2*pair]);
            size_t num_pages = cast(uint)place[2*pair + 1];
            num_pages = (num_pages / 4096) + (num_pages % 4096 == 0 ? 0 : 1);
            ptr = (ptr >> 12);

            size_t offset = cast(size_t)(ptr / 8);
            size_t within = cast(size_t)(ptr % 8);

            for(int i = 0; i < num_pages; i++){
                ubyte section = pages[offset];
                section = cast(ubyte)(section | (1u << (7 - within)));
                
                pages[offset] = section;
                
                within++;
                offset = offset + (within == 8 ? 1 : 0);
                within = (within == 8 ? 0 : within);
            }
        }   
    }
    
    return;
}

//in our bitmap, we will enforce that the page table is in reverse big endian. 
//That means that each bit essentially from the left represents an offset relative to its offset in code
size_t find_free_page(ubyte *bitmap){
    size_t cycles;
    size_t offset;

    size_t address = 0;
    for(; cycles < pages.length; cycles++){
        //if byte in bitmap isnt full
        if(bitmap[cycles] == 0xFF){
            goto proceed;
        }
        
        for(int i = 7; i >= 0; i--){
            if(((bitmap[cycles] >> i) & 0b00000001) == 0){
                offset = cycles * 8 - 1; //right? because 8 * 4 = 32, but the bit is 31.
                offset = offset + (8 - i); //this should be fine. on the first bit, the number is 32, which is what we want

                ubyte temp = 1;
                temp = cast(ubyte)(temp << i);

                bitmap[cycles] = bitmap[cycles] | temp;

                goto cont;
            }
        }
        
        proceed:
    }

    cont:
    offset = offset * 4096;
    return offset;
}

void *palloc(size_t n);
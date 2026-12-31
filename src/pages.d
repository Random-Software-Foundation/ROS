module pages;

import kfdt;
import cstdlib;
import dstdlib;
import kstdlib;
import video;

extern(C):
@trusted:
@nogc:
nothrow:
@live:

extern void reload_tlb();

//page information, borrowed from Operating Systems In 1000 Lines
enum uint SATP_SV32 = 1u << 31;
enum uint PAGE_V = 1u << 0; //valid bit
enum uint PAGE_R = 1u << 1; //let page be readable
enum uint PAGE_W = 1u << 2; //let page be writable
enum uint PAGE_X = 1u << 3; //let page be executable
enum uint PAGE_U = 1u << 4; //user accessable : probably not used here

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

__gshared const total_tables = 1024;
__gshared PAGE_TABLE *kernel_root_page_table = cast(PAGE_TABLE *)0xFFC00000;

PAGE_TABLE *find_next_kernel_page_table_allocation(){
    uint *page_table = cast(uint *)0xFFC00000;
    size_t table_size = 1024;

    uintptr_t last_allocation = 0;
    //find the next free allocation
    for(int i = 0; i < table_size; i++){
        if((page_table[i] & 1u) && (page_table[i]&0x0E) == 0){
            if(((page_table[i] >> 10) << 12) > last_allocation){
                last_allocation = (page_table[i] >> 10) << 12;
            }
        }
    }

    if(last_allocation >= (0xFFFFFFFF - 4095)){
        return null;
    }

    return cast(PAGE_TABLE *)(&((cast(uint *)last_allocation)[1024]));
}

void *get_kernel_page_table_physical_address(){
    uintptr_t entry = kernel_root_page_table.get_index(((cast(uintptr_t)kernel_root_page_table)>>22));
    return cast(void *)(((entry >> 10)<<12));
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
void *find_free_page(){
    size_t cycles = 0;
    size_t offset = 0;

    for(; cycles < pages.length; cycles++){
        //if byte in bitmap isnt full
        if(pages[cycles] == 0xFF){
            goto proceed;
        }
        
        for(int i = 7; i >= 0; i--){
            if(((pages[cycles] >> i) & 0b00000001) == 0){
                offset = cycles * 8 - 1; //right? because 8 * 4 = 32, but the bit is 31.
                offset = offset + (8 - i); //this should be fine. on the first bit, the number is 32, which is what we want

                ubyte temp = 1;
                temp = cast(ubyte)(temp << i);

                pages[cycles] = pages[cycles] | temp;

                goto cont;
            }
        }
        
        proceed:
    }

    cont:
    return cast(void *)(offset * 4096);
}

// because find_free_page() automatically invalidates such page upon giving, 
// we do need to have a seperate function to find the number of free pages
size_t count_free_pages(){
    size_t count = 0;
    for(int i = 0; i < pages.length; i++){
        ubyte b = pages[i];
        count = count + ((~(pages[i] >> 7)) & 1u) + ((~(pages[i] >> 6)) & 1u) + ((~(pages[i] >> 5)) & 1u) + ((~(pages[i] >> 4)) & 1u) + ((~(pages[i] >> 3)) & 1u) + ((~(pages[i] >> 2)) & 1u) + ((~(pages[i] >> 1)) & 1u) + ((~(pages[i] >> 0)) & 1u);
    }

    return count;
}

//counts how many pages a page table uses
size_t count_page_table_usage(PAGE_TABLE *table){
    size_t counter = 1; //including root page table
    for(int i = 0; i < 1024; i++){
        size_t table_content = table.get_index(i);
        if((table_content & 0xFu) == 1u){
            counter = counter + 1;
        }
    }
    return counter;
}

//returns number of pages allocated
size_t palloc(size_t n){
    assert(n < 1022);

    if(kernel_root_page_table.get_index(0) == 0){
        PAGE_TABLE *new_table = find_next_kernel_page_table_allocation();
        kernel_root_page_table.set_index(0, (((cast(uintptr_t)new_table)>>12) << 10) + PAGE_V);
    }

    PAGE_TABLE *secondary = cast(PAGE_TABLE *)((kernel_root_page_table.get_index(0) >> 10) << 12);

    for(int i = 1; i < n + 1; i++){
        //its so cooked this is an o(n^2) operation 🥀
        uintptr_t temp = cast(uintptr_t)find_free_page();
        if(temp == 0){
            return i - 1;
        }
        secondary.set_index(i, (((temp >> 12)<<10) + PAGE_V + PAGE_W + PAGE_R));
    }

    reload_tlb();

    return n;
}

//Note: this kills the KERNEL's mapping of the memory region.
//      does not destroy pages.d's allocation of it;
void destroy_temporary_allocation(){
    if(kernel_root_page_table.get_index(0) != 0){
        PAGE_TABLE *secondary = cast(PAGE_TABLE *)((kernel_root_page_table.get_index(0) >> 10) << 12);
        for(int i = 0; i < 1024; i++){
            secondary.set_index(i, 0);
        }
    }
    return;
}

//Note: this ACTUALLY destroys the reference of this block
//      in the pages[] block
void destroy_page(void *physical_address){
    if(cast(uintptr_t)physical_address % 4096){
        PANIC("destroy_page() attempted to free a region of memory not aligned to a page");
    }

    uintptr_t entry = (cast(uintptr_t)physical_address) >> 12;

    size_t block = entry/8;
    size_t bit = entry % 8;

    pages[block] = cast(ubyte)(pages[block] | (1u << (7 - bit)));

    return;
}
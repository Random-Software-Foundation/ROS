module kpage;
import ldc.attributes;
@section(".booting.paging_setup"):

import kstdlib;

extern(C):
@nogc:
nothrow:
@trusted:
@live:
private:

/*
    After some discussion with gemini, this is the 5 step process that we came up with:
    1: the pre-kernel maps boot.asm with its physical address
    2: the pre-kernel maps the FDT
    3: The pre-kernel then maps the entire kernel
    4: The prekernel jumps to the kernel
    5: the kernel un-maps the weird little identity map at the start
*/

//page information, borrowed from Operating Systems In 1000 Lines
enum uint SATP_SV32 = 1u << 31;
enum uint PAGE_V = 1u << 0; //valid bit
enum uint PAGE_R = 1u << 1; //let page be readable
enum uint PAGE_W = 1u << 2; //let page be writable
enum uint PAGE_X = 1u << 3; //let page be executable
enum uint PAGE_U = 1u << 4; //user accessable : probably not used here

//kernel information
extern __gshared ubyte _boot_code_start;
extern __gshared ubyte _boot_code_end;
extern __gshared ubyte _boot_stack_bottom;
extern __gshared ubyte _boot_stack_top;
extern __gshared ubyte _boot_end; //technically this is the byte before the start of the kernel

const size_t size = 1024;
struct PAGE_TABLE{
    extern(C):
    @nogc:
    nothrow:
    @trusted:
    @live:

    private:
        uint first;
    public:
        @section(".booting.paging_setup")
        uint get_index(size_t index){
            assert(index < size);
            return (&first)[index];
        }
        @section(".booting.paging_setup"):
        void set_index(size_t index, uint number){
            assert(index < size);
            (&first)[index] = number;
            return;
        }
        @section(".booting.paging_setup"):
        void unmap_boot(){
            return;
        }
}

public void *set_page_table(void *dtb){
    void *new_ptr;

    //first, set everything into that area null
    {
        ubyte *clear = cast(ubyte *)&_page_table_start;
        for(size_t i = 0; i < cast(size_t)(cast(uintptr_t)&_page_table_end - cast(uintptr_t)&_page_table_start); i++){
            clear[i] = 0;
        }
    }

    PAGE_TABLE *root = cast(PAGE_TABLE *)(cast(size_t)&_page_table_start);
    PAGE_TABLE *secondary = cast(PAGE_TABLE *)&(cast(uint *)root)[1024];
    uint *next = &(cast(uint *)secondary)[1024];
    //boot
    {
        /*
            Co-authored by Gemini (helping with the math and code review)
            I had to familiarize myself with the paging mechanism
        */
        {
            uint entry = (cast(uint)(&_boot_code_start) >> (12 + 10)) & 0x3FF;
            uint subentry = (cast(uint)(&_boot_code_start) >> (12)) & 0x3FF;
            size_t num_pages = (cast(size_t)&_boot_code_end - cast(size_t)&_boot_code_start)/4096;

            root.set_index(entry, (((cast(size_t)secondary >> 12)<<10) + PAGE_V));
            for(int i = 0; i < num_pages; i++){
                secondary.set_index(subentry + i, (entry << (12 + 10 - 2 /*reserved for software*/)) + ((subentry+i) << 10) + PAGE_V + PAGE_R + PAGE_X);
            }
        }

        //my try on paging with the boot stack
        /*
            Reviewed by Gemini (code review)
        */
        {
            uint entry = cast(uint)(&_boot_stack_bottom) >> (12 + 10) & 0x3FF;
            uint subentry = cast(uint)(&_boot_stack_bottom) >> (12) & 0x3FF;
            
            secondary.set_index(subentry, ((entry << (12 + 10 - 2)) + (subentry << 10) + PAGE_V + PAGE_W + PAGE_R));
        }

        {
            //we should PROBABLY map the page table itself and set it to read only
            //where to map it....
            //lets map it to like something stupid like 0xFFC00000 (my kernel must hate me lmao)
            uint index = cast(uint)((0xFFC00000 >> (12 + 10)) & 0x3FF);
            uint entry = (((cast(uint)&_page_table_start) >> 12) << 10) + PAGE_V + PAGE_R + PAGE_W;
            root.set_index(index, entry);

            //its also probably wise to map the page table to its physical address until a teardown is needed
            root.set_index((cast(uint)(&_page_table_start) >> (12 + 10)) & 0x3FF, ((((cast(uint)&_page_table_start) >> 12) << 10) + PAGE_V + PAGE_R + PAGE_W));
        }

        {
            //for each page in the kernel 
            for(size_t i = cast(size_t)&_kernel_code_start; i<cast(size_t)&_kernel_code_end; i = i + 4096){
                //the kernel addresses are virtual according to the linker
                //the physical addresses are always 0xC000000000 - _physical_end

                uint vhigh = cast(uint)(i >> (12 + 10)) & 0x3FF;
                uint vlow = cast(uint)(i >> (12)) & 0x3FF;
                uint paddr = cast(uint)(i - ((0xC0000000) - cast(uint)(&_physical_end)));

                //first check if there is an entry, then jump to that address
                if(root.get_index(vhigh) != 0){
                    PAGE_TABLE *temp = cast(PAGE_TABLE *)((root.get_index(vhigh) >> 10) << 12);
                    temp.set_index(vlow, ((paddr >> 12) << 10) + PAGE_V + PAGE_R + PAGE_X);
                }
                //null, create new entry
                else{
                    PAGE_TABLE *temp = cast(PAGE_TABLE *)next;
                    next = &(next[1024]);   //later on, we MIGHT want to check if this is possible. 
                                            //For now idgaf becasue 4 MiB is practically the largest a page table can get 
                    root.set_index( vhigh, (((cast(uintptr_t)(temp)) >> 12) << 10) + PAGE_V );
                    
                    //reload... because I don't trust myself LMAO
                    temp = cast(PAGE_TABLE *)((root.get_index(vhigh) >> 10) << 12);
                    temp.set_index(vlow, ((paddr >> 12) << 10) + PAGE_V + PAGE_R + PAGE_X);
                }
            }
        }

        {
            //rodata should roughly be the same LOL, just remove execute permissions (that would be bad)
            for(size_t i = cast(size_t)&_rodata_start; i<cast(size_t)&_rodata_end; i = i + 4096){
                uint vhigh = cast(uint)(i >> (12 + 10)) & 0x3FF;
                uint vlow = cast(uint)(i >> (12)) & 0x3FF;
                uint paddr = cast(uint)(i - ((0xC0000000) - cast(uint)(&_physical_end)));

                //first check if there is an entry, then jump to that address
                if(root.get_index(vhigh) != 0){
                    PAGE_TABLE *temp = cast(PAGE_TABLE *)((root.get_index(vhigh) >> 10) << 12);
                    temp.set_index(vlow, ((paddr >> 12) << 10) + PAGE_V + PAGE_R);
                }
                //null, create new entry
                else{
                    PAGE_TABLE *temp = cast(PAGE_TABLE *)next;
                    next = &(next[1024]); 
                    root.set_index( vhigh, (((cast(uintptr_t)(temp)) >> 12) << 10) + PAGE_V );
                    
                    temp = cast(PAGE_TABLE *)((root.get_index(vhigh) >> 10) << 12);
                    temp.set_index(vlow, ((paddr >> 12) << 10) + PAGE_V + PAGE_R);
                }
            }
        }

        {
            //fdt, same idea. I'm going to borrow the ENTIRE thing LOL
            for(size_t i = cast(size_t)&_fdt_reserves_start; i<cast(size_t)&_fdt_reserves_end; i = i + 4096){
                uint vhigh = cast(uint)(i >> (12 + 10)) & 0x3FF;
                uint vlow = cast(uint)(i >> (12)) & 0x3FF;
                uint paddr = cast(uint)(i - ((0xC0000000) - cast(uint)(&_physical_end)));

                //first check if there is an entry, then jump to that address
                if(root.get_index(vhigh) != 0){
                    PAGE_TABLE *temp = cast(PAGE_TABLE *)((root.get_index(vhigh) >> 10) << 12);
                    temp.set_index(vlow, ((paddr >> 12) << 10) + PAGE_V + PAGE_R + PAGE_W);
                }
                //null, create new entry
                else{
                    PAGE_TABLE *temp = cast(PAGE_TABLE *)next;
                    next = &(next[1024]); 
                    root.set_index( vhigh, (((cast(uintptr_t)(temp)) >> 12) << 10) + PAGE_V);
                    
                    temp = cast(PAGE_TABLE *)((root.get_index(vhigh) >> 10) << 12);
                    temp.set_index(vlow, ((paddr >> 12) << 10) + PAGE_V + PAGE_R + PAGE_W);
                }
            }
        }

        //stack guard is meant to be un-mapped.
        //skipped.

        {
            //me when I just borrow the code again LOL
            for(size_t i = cast(size_t)&_stack_bottom; i<cast(size_t)&_stack_top; i = i + 4096){
                uint vhigh = cast(uint)(i >> (12 + 10)) & 0x3FF;
                uint vlow = cast(uint)(i >> (12)) & 0x3FF;
                uint paddr = cast(uint)(i - ((0xC0000000) - cast(uint)(&_physical_end)));

                //first check if there is an entry, then jump to that address
                if(root.get_index(vhigh) != 0){
                    PAGE_TABLE *temp = cast(PAGE_TABLE *)((root.get_index(vhigh) >> 10) << 12);
                    temp.set_index(vlow, ((paddr >> 12) << 10) + PAGE_V + PAGE_R + PAGE_W);
                }
                //null, create new entry
                else{
                    PAGE_TABLE *temp = cast(PAGE_TABLE *)next;
                    next = &(next[1024]); 
                    root.set_index( vhigh, (((cast(uintptr_t)(temp)) >> 12) << 10) + PAGE_V);
                    
                    temp = cast(PAGE_TABLE *)((root.get_index(vhigh) >> 10) << 12);
                    temp.set_index(vlow, ((paddr >> 12) << 10) + PAGE_V + PAGE_R + PAGE_W);
                }
            }
        }

        uintptr_t next_megapage;
        {
            //this is both .data and .bss. They only affect first layer
            for(size_t i = cast(size_t)&_data_start; i<(cast(size_t)&_bss_end); i = i + 4194304){
                uint vhigh = cast(uint)(i >> (12 + 10)) & 0x3FF;
                uint paddr = cast(uint)(i - ((0xC0000000) - cast(uint)(&_physical_end)));
                paddr = ((paddr >> 12) << 10) + PAGE_V + PAGE_R + PAGE_W;

                //map immediately
                root.set_index(vhigh, paddr);
                
                next_megapage = (vhigh << 22);
            }
            next_megapage = next_megapage + 4194304;
        }

        //Fixed by GEMINI (code all written by Gemini) 
        {
            //starts with index and physical address
            uintptr_t idx   = (next_megapage >> 22) & 0x3FF;
            uintptr_t paddr = cast(uintptr_t)dtb;

            root.set_index(idx,     ((paddr >> 22) << 20) + PAGE_V + PAGE_R);
            root.set_index(idx + 1, (((paddr + 4194304) >> 22) << 20) + PAGE_V + PAGE_R);

            //wait lowkey this is more efficient LMAO. I've been goofing around in my previous version
            new_ptr = cast(void *)(next_megapage + (paddr & 0x3FFFFF));
        }
    }
    return new_ptr;
}

void test_paging(){
    size_t a0 = cast(size_t)'h';
    size_t a1 = 0;
    size_t a2 = 0;
    size_t a3 = 0;
    size_t a4 = 0;
    size_t a5 = 0;
    size_t a6 = 0;
    size_t a7 = 1;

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
    return;
}
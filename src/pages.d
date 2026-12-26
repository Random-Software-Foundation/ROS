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

//page information, borrowed from Operating Systems In 1000 Lines
enum uint SATP_SV32 = 1u << 31;
enum uint PAGE_V = 1u << 0; //valid bit
enum uint PAGE_R = 1u << 1; //let page be readable
enum uint PAGE_W = 1u << 2; //let page be writable
enum uint PAGE_X = 1u << 3; //let page be executable
enum uint PAGE_U = 1u << 4; //user accessable : probably not used here

__gshared const size_t page_count = 0x20;
__gshared ubyte _kernel_start;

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
            assert(index < size);
            return (&first)[index];
        }
        void set_index(size_t index, uint number){
            assert(index < size);
            (&first)[index] = number;
            return;
        }
        void unmap_boot(){
            return;
        }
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
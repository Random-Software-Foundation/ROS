module kernel;

import kpage;
import video;
import kfdt;
import dstdlib;
import kstdlib;
import cstdlib;
import pages;
import kmemory;
import rootprocess;
import ldc.llvmasm : __asm;
import processes;
import rootprocess;

@nogc:
nothrow:
@live:
@system:
extern(C):

extern void reload_tlb();
extern void init_interrupts();

void kernel_setup(size_t HART_ID, void* DEVICE_TREE_POINTER, void *DTP_PHYSICAL_ADDRESS){
    putchar('\n');

    putstr("Starting Stage 1 Kernel\n");
    putchar('\n');

    //initialized memory
    memset(&_bss_start, 0, ((cast(size_t)&_bss_end) - (cast(size_t)&_bss_start)));
    putstr("Initialized Memory\n");
    putchar('\n');

    //initialize memory for the fdt processor
    memset(cast(void *)&_fdt_memory_start, 0, (cast(size_t)&_fdt_memory_end - cast(size_t)&_fdt_memory_start));
    putstr("Initialized memory block for /memory storage.\n");

    //initialize reserved-memory for fdt processor
    memset(cast(void *)&_fdt_reserved_memory_start, 0, (cast(size_t)&_fdt_reserved_memory_end- cast(size_t)&_fdt_reserved_memory_start));
    putstr("Initialized memory block for /reserved-memory storage.\n");

    memset(cast(void *)&_fdt_memory_offset_start, 0, (cast(size_t)&_fdt_memory_offset_end - cast(size_t)&_fdt_memory_offset_start));
    putstr("Initialized memory block for the reserved offset block storage.\n");

    init_fdt(cast(FDT_HEADER *)DEVICE_TREE_POINTER);

    //we must remap the fdt 🥀
    {
        uintptr_t physical_address = cast(uintptr_t)DTP_PHYSICAL_ADDRESS;
        physical_address = physical_address - (physical_address % 4096);

        uintptr_t virtual_address = cast(uintptr_t)DEVICE_TREE_POINTER;
        virtual_address = virtual_address - (virtual_address % 4096);

        //I think to prevent anything cooked mathematically, I'll pull the bottom towards the lower end of its page and the top to the higher end
        //im also scared that get_fdt_end() can overflow since I did map the tree to the last few megabytes of ram
        size_t page_count = (cast(uintptr_t)get_fdt_end() % 4096 != 0 ? ((cast(uintptr_t)get_fdt_end() >> 12) << 12) + 4095 : ((cast(uintptr_t)get_fdt_end() >> 12) << 12)) - ((cast(uintptr_t)get_fdt_start() >> 12) << 12);
        page_count++;
        page_count = page_count/4096;
        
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

        if(last_allocation == 0){
            PANIC("???????????? Dawg is our page table stupid?\n");
        }
        else{
            last_allocation = cast(uintptr_t)&((cast(uint *)last_allocation)[1024]);
        }
        
        page_table[(virtual_address >> 22)] = ((last_allocation >> 12) << 10) + (1u << 0);
        page_table[(virtual_address >> 22) + 1] = 0;

        //time to remap ts FAAAAH
        //Gemini: code review | What went wrong was that I LOWKEY just forgot to write some maths lol
        for(uint i = 0; i < page_count; i++){
            uint vhigh = (cast(uint)(virtual_address + i*4096) >> (12 + 10)) & 0x3FF;
            uint vlow = (cast(uint)(virtual_address + i*4096) >> (12)) & 0x3FF;
            uint paddr = (cast(uint)physical_address + i*4096) >> 12;

            if(page_table[vhigh] == 0){
                last_allocation = cast(uintptr_t)&(cast(uint *)last_allocation)[1024];
                page_table[vhigh] = ((last_allocation >> 12) << 10) + (1u << 0);
            }
            uint *temp = cast(uint *)(((page_table[vhigh]) >> 10) <<12);
            temp[vlow] = (paddr << 10) + (1u << 0) + (1u << 1);
        }
        reload_tlb();
    }

    //we initialize the thingy again.
    memset(cast(void *)&_fdt_memory_start, 0, (cast(size_t)&_fdt_memory_end - cast(size_t)&_fdt_memory_start));
    putstr("Initialized memory block for /memory storage.\n");

    memset(cast(void *)&_fdt_reserved_memory_start, 0, (cast(size_t)&_fdt_reserved_memory_end- cast(size_t)&_fdt_reserved_memory_start));
    putstr("Initialized memory block for /reserved-memory storage.\n");

    memset(cast(void *)&_fdt_memory_offset_start, 0, (cast(size_t)&_fdt_memory_offset_end - cast(size_t)&_fdt_memory_offset_start));
    putstr("Initialized memory block for the reserved offset block storage.\n");

    init_fdt(cast(FDT_HEADER *)DEVICE_TREE_POINTER);

    putstr("Initializing paging");
    init_paging(DTP_PHYSICAL_ADDRESS);

    putchar('\n');
    putstr("OK.");
    putchar('\n');

    kernel(HART_ID);

    return;
}

@trusted
@live
extern(C) void kernel(size_t HART_ID){
    {
        putstr("Starting Stage 2 kernel...");
        putchar('\n');
    }

    init_kmalloc();

    //lets try allocating "H E L L O W O R L D ! \n \0";
    char *s = cast(char *)kmalloc(14);
    s[0] = 'H';
    s[1] = 'E';
    s[2] = 'L';
    s[3] = 'L';
    s[4] = 'O';
    s[5] = ' ';
    s[6] = 'W';
    s[7] = 'O';
    s[8] = 'R';
    s[9] = 'L';
    s[10] = 'D';
    s[11] = '!';
    s[12] = '\n';
    s[13] = '\0';

    puts(s);

    //now, it is time to lock in
    //for now I have no solution for this, I'm just gonna allocate 8192 items onto the heap LOL
    size_t root_ID = ROSCreateChildTask(&root_process, null);

    init_interrupts();

    INTERRUPT_INFO *psuedo_interrupt = kmalloc(INTERRUPT_INFO.sizeof);

    //if it ever returns... well that means that something really bad happened;
    for(;;){
        PANIC("");
    }
}
module kmemory;

import pages;
import video;
import cstdlib;
import dstdlib;
import kstdlib;

extern(C):
@nogc:
nothrow:
@trusted:

struct KM_BLOCK{
    size_t size;
    KM_BLOCK *next;
    KM_BLOCK *prev;
    bool is_free;
    bool padding1;
    bool padding2;
    bool padding3;
}

//the kernel starts at 0xC0000000
__gshared const size_t kernel_page_table_mapping_index = 768;
__gshared size_t kernel_page_table_starting_index;
__gshared uintptr_t kernel_heap_start;
__gshared uintptr_t kernel_next_page_location;

void init_kmalloc(){
    palloc(5); //initialize with 5 pages of heap memory;

    //first check if there is a continuous array of memory after the kernel.
    //if not, we fucked up

    size_t last_used = 0;

    for(int i = kernel_page_table_mapping_index; i < 1024 - 1; i++){
        //only activates if the current index is somehow a null entry and the next one isn't
        if(kernel_root_page_table.get_index(i) == 0 && kernel_root_page_table.get_index(i + 1) != 0){
            PANIC("Malloc could not garuntee that virtual memory after kernel is free");
        }
        if(kernel_root_page_table.get_index(i) != 0 && kernel_root_page_table.get_index(i + 1) == 0){
            last_used = i;
            break;
        }
    }
    last_used++;

    kernel_page_table_starting_index = last_used;
    kernel_heap_start = last_used * cast(size_t)(0x400000);
    kernel_next_page_location = kernel_heap_start + (5 * 4096);

    //then we have to map that into kernel memory

    PAGE_TABLE *table = find_next_kernel_page_table_allocation();
    kernel_root_page_table.set_index(last_used, (((cast(uintptr_t)table >> 12)<<10) + PAGE_V));

    //here, we'll start at the 4MiB bounds. 
    //I dont know I just really like being at the start of page tables

    for(int i = 0; i < 5; i++){
        //we'll do the safe way. All mappings are in the 0 section of the kernel's own page table
        PAGE_TABLE *temp_mapping = cast(PAGE_TABLE *)((kernel_root_page_table.get_index(0) >> 10) << 12);
        uintptr_t paddr = ((temp_mapping.get_index(i + 1) >> 10) << 12);

        table.set_index(i, (((paddr >> 12) << 10) + PAGE_R + PAGE_W + PAGE_V));
    }

    //now, we can also just do the funny thing now
    destroy_temporary_allocation();
    reload_tlb();
    
    KM_BLOCK *temp = cast(KM_BLOCK *)kernel_heap_start;
    temp.size = 5 * 4096 - KM_BLOCK.sizeof;
    temp.prev = null;
    temp.next = null;
    temp.is_free = true;

    return;
}

void *kmalloc(size_t n){
    //first align n
    n = n + (n%8 == 0 ? 0 : (8 - (n%8)));

    uintptr_t allocation = 0;
    KM_BLOCK *next;
    uintptr_t expected;

    //a simple memory allocator is gonna be enough for now
    //we'll use a simple linked list allocator
    KM_BLOCK *current = cast(KM_BLOCK *)kernel_heap_start;
    while(current.next != null && (current.is_free == false || current.size < n)){
        current = current.next;
    }

    //if there is no more allocation to be made:
    if(cast(uintptr_t)current > kernel_next_page_location - KM_BLOCK.sizeof){
        return null;
    }

    //then we check the heap
    expected = cast(uintptr_t)current + KM_BLOCK.sizeof;

    if(kernel_next_page_location - expected < n){
        goto closing;
    }

    //now that a block DOES exist
    next = cast(KM_BLOCK *)(expected + n);
    
    next.prev = current;
    next.next = current.next;
    next.is_free = true;
    next.size = current.size - KM_BLOCK.sizeof - n;
    
    current.next = next;
    current.size = n;
    current.is_free = false;

    allocation = expected;

    closing:
    return cast(void *)allocation;
}

void kfree(void *ptr){
    bool found = false;
    KM_BLOCK *current = cast(KM_BLOCK *)kernel_heap_start;
    while(current.next != null){
        if((cast(uintptr_t)current + KM_BLOCK.sizeof) == cast(uintptr_t)ptr){
            found = true;
            break;
        }
        current = current.next;
    }

    if(!found){
        return;
    }

    current.is_free = true;
    
    KM_BLOCK *prev = current.prev;
    KM_BLOCK *next = current.next;
    if(prev != null && prev.is_free == true){
        prev.next = next;
        if(next != null){
            next.prev = prev;
        }
        
        prev.size = prev.size + current.size + KM_BLOCK.sizeof;
    }

    current = next;
    if(current == null){
        return;
    }

    next = current.next;
    if(prev != null && current.is_free && prev.is_free){
        prev.next = next;
        next.prev = prev;
        prev.size = prev.size + current.size + KM_BLOCK.sizeof;
    }

    return;
}

//this gets 1 singular page LMAO
void *kgetpage(){
    size_t num_pages = palloc(1);
    if(num_pages != 1){
        return null;
    }

    //the current new page is here, we update it as the following
    PAGE_TABLE *zero = cast(PAGE_TABLE *)(((kernel_root_page_table.get_index(0)) >> 10)<< 12);
    uintptr_t temp = (((cast(uintptr_t)(zero.get_index(1))) >> 10) << 12);

    uintptr_t high = (kernel_next_page_location >> (12 + 10)) & 0x3FF;
    uintptr_t low = (kernel_next_page_location >> 12) & 0x3FF;

    PAGE_TABLE *table = cast(PAGE_TABLE *)(((kernel_root_page_table.get_index(high)) >> 10) << 12);
    if(table == null){
        table = cast(PAGE_TABLE *)find_next_kernel_page_table_allocation();
        assert(table != null);
        (kernel_root_page_table.set_index(high, (((cast(uintptr_t)table)>>12)<<10) + PAGE_V));
    }

    table.set_index(low, (((temp >> 12) << 10) + PAGE_W + PAGE_R + PAGE_V));
    kernel_next_page_location = kernel_next_page_location + 4096;

    destroy_temporary_allocation();
    reload_tlb();

    return cast(void *)(kernel_next_page_location - 4096);
}
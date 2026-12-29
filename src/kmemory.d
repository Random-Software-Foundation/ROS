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

size_t extend_heap(size_t pages){
    //calculate the size necesary
    if(pages > (0xC1400000 - kernel_next_page_location + 1)/4096){
        return 0;
    }
    
    size_t pages_allocated = palloc(pages);
    PAGE_TABLE *zero = cast(PAGE_TABLE *)((kernel_root_page_table.get_index(0) >> 10) << 12);
    for(size_t i = 1; i <= pages_allocated; i++){
        uintptr_t entry = ((kernel_next_page_location >> 12) << 10);
        
        //The entry doesn't exist
        if(kernel_root_page_table.get_index((kernel_next_page_location >> (12 + 10)) & 0x3FF) == 0){
            kernel_root_page_table.set_index((kernel_next_page_location >> (12 + 10)), (((cast(uintptr_t)find_next_kernel_page_table_allocation()) >> 12) << 10) + PAGE_V);
        }
        PAGE_TABLE *temp = cast(PAGE_TABLE *)((cast(uintptr_t)(cast(PAGE_TABLE *)kernel_root_page_table.get_index(((kernel_next_page_location >> 22) & 0x3FF))) >> 10) << 12);
        
        uintptr_t page_address = ((zero.get_index(i) >> 10) << 12);

        temp.set_index(((kernel_next_page_location >> 12) & 0x3FF), ((page_address >> 12) << 10) + PAGE_V + PAGE_W + PAGE_R);
        kernel_next_page_location = kernel_next_page_location + 4096;
    }

    destroy_temporary_allocation();
    reload_tlb();

    return pages_allocated;
}

size_t decrease_heap_size(size_t pages){
    //we want to leave some space for the heap
    if(kernel_heap_start >= (kernel_next_page_location - (pages * 4096) - (5 * 4096))) {
        return 0;
    }
    
    //removing the page
    for(int i = 0; i < pages; i++){
        kernel_next_page_location = kernel_next_page_location - 4096;
        //just delete the entries

        size_t block = (kernel_next_page_location >> (12 + 10)) & 0x3FF;
        size_t entry = (kernel_next_page_location >> 12) & 0x3FF;

        PAGE_TABLE *secondary = cast(PAGE_TABLE *)kernel_root_page_table.get_index(block);
        uintptr_t paddr = (secondary.get_index(entry) >> 10) << 12;
        secondary.set_index(entry, 0);
        destroy_page(cast(void *)paddr);
    }

    reload_tlb();

    return pages;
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

    //if we reached near the end
    //we roughly expect a loss of 8 bytes (ulong)
    if(cast(uintptr_t)current > kernel_next_page_location - KM_BLOCK.sizeof - 8){
        size_t extension = (n/4096) + (n%4096 == 0 ? 0 : 1);
        size_t pages = extend_heap(extension);
        if(pages < extension){
            goto closing;
        }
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
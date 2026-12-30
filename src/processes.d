module processes;

import video;
import cstdlib;
import dstdlib;
import kstdlib;
import pages;
import trap_handler;

extern(C):
@nogc:
nothrow:
@live:
@trusted:

extern void reload_tlb();
extern void reload_page_table(void *table);

//every single process in this kernel uses this API. 
//So the design needs to be EXTREMELY careful

//if a process is in HARDWARE, SOFTWARE or DEAD, then it cannot run
//if hardware, then you have to wait until hardware IO finishes
enum TASK_STATUS : size_t {
    DEAD = 0,       //Currently dead: should not continue to execute, can be used to allocate another process
    AVAILABLE = 1,  //Available to be scheduled by the scheduler
    RUNNING = 2,    //Currently running according to the scheduler
    
    //I've made unavailibility into two distinct catagories
    //while it might be more reasonable to have one singular unavailable status,
    //  I placed it here for debugging purposes
    //  in actuallity its just one "UNAVAILIBLE" status
    //furthermore, the scheduler does not need to know why the process cannot execute, 
    //  it only needs to know that it cannot
    //  and no, making a debugging feature makes it easier for this scheduler to break
    //  I'm NOT adding it

    HARDWARE = 3,   //Currently unavailable due to hardware
    SOFTWARE = 4,   //Currently unavailable due to other software
}

struct TASK{
    size_t ID;
    size_t status; //enumerated by process status
    uintptr_t page_table;
    size_t parent_process;

    //scratch pad registers
    size_t a0;
    size_t a1;
    size_t a2;
    size_t a3;
    size_t a4;
    size_t a5;
    size_t a6;
    size_t a7;

    size_t s0;
    size_t s1;
    size_t s2;
    size_t s3;
    size_t s4;
    size_t s5;
    size_t s6;
    size_t s7;
    size_t s8;
    size_t s9;
    size_t s10;
    size_t s11;

    size_t t0;
    size_t t1;
    size_t t2;
    size_t t3;
    size_t t4;
    size_t t5;
    size_t t6;

    size_t zero;
    size_t ra;
    size_t sp;
    size_t gp;
    size_t tp;

    size_t sepc;
    size_t sstatus;
    size_t stval;
}

//A process typically has an ID of its position in the array
//however this may change and IDs will not always be exactly equal to its position in the array
__gshared const size_t MAX_TASKS = 1024;
__gshared TASK[MAX_TASKS] tasks;
__gshared size_t num_tasks = 0;
__gshared size_t last_task_index;

//ideally this should be calculated. For now, we'll hardcode it
__gshared const size_t MAX_TIME = 500000;
__gshared const size_t MIN_TIME = 100000;
__gshared const size_t QUANTA   = 10000000;

/*
    bool inheriting:    as suggested, this creates a thread.
                        you can imagine as if a thread is a process that inherits most of the page table
    
    uintptr_t entry:    This is an entry point given by the parent thread or parent process
    uintptr_t stack:    This is given by the kernel.

    The accessible API for ROSCreateTask in usermode is:
    ROSCreateTask(bool inheriting, uintptr_t entry)
*/
size_t ROSCreateTask(bool inheriting, uintptr_t entry, uintptr_t stack);

//This destroys the current task, we do not expose task_ID because a process can destroy another process
size_t ROSDestroyTask();

//This destroys child processes, this one has multiple checks to make sure task_ID indeed is a child of the current process
size_t ROSDestroyChildTask(size_t task_ID);

/*
    These functions should only be used by the operating system. Therefore it should not be exposed by the OS
*/
private ulong read_time(){
    //I had Gemini teach me what this block of code means
    //essentially:
    //I reserve 3 types of information in 32 bit chunks
    uint high, low, high2;
    do {
        //in here, rdtimeh is a psuedo instruction that reads the top 32 bits of the 64 bit time control register
        //rdtime reads the entire register
        //because rdtime is 64 bit while our stuff is 32 bit, the top 32 bits are removed
        asm @nogc nothrow @system{
            `
                rdtimeh %0
                rdtime  %1
                rdtimeh  %2
            `
            : "=r"(high), "=r"(low), "=r"(high2);
        }
    }
    while(high != high2);
    return (cast(ulong)high << 32) | low;
}

private void ROSSetTimer(){
    //suppose that we use the half-second as our general time
    size_t time;
    if(num_tasks != 0){
        time = (QUANTA / num_tasks);
    }
    else{
        time = MAX_TIME;
    }

    if(time < MIN_TIME){
        time = MIN_TIME;
    }
    else if(time > MAX_TIME){
        time = MAX_TIME;
    }
    //the algorithm I designed above isn't actually the best, 

    //then we set the timer and then return
    ulong set_time = read_time() + time;
    uint low = cast(uint)(set_time & 0xFFFFFFFF);
    uint high = cast(uint)((set_time >> 32) & 0xFFFFFFFF);

    create_exception(low, high, 0, 0, 0, 0, 0, 0x54494D45);

    return;
}

size_t get_current_process(){
    for(int i = 0; i<MAX_TASKS; i++){
        if(tasks[i].status == RUNNING){
            return i;
        }
    }
    return MAX_TASKS + 1;
}

//this is the scheduler, I just copied the same arguments as the trap handler LMAOOOOO
void ROSRunScheduler(size_t stval, INTERRUPT_INFO* information){
    //find the current running process
    size_t current_process_index = get_current_process();

    //suppose the kernel is the only process
    if(current_process_index == MAX_TASKS + 1){
        goto start_running;
    }

    (tasks[current_process_index]).status = AVAILABLE;

    //first thing's first, WHATEVER the FUCK is in the kernel's stack right now needs to be saved.
    {
        TASK *current_task = &tasks[current_process_index];

        current_task.s0 = information.s0;
        current_task.s1 = information.s1;
        current_task.s2 = information.s2;
        current_task.s3 = information.s3;
        current_task.s4 = information.s4;
        current_task.s5 = information.s5;
        current_task.s6 = information.s6;
        current_task.s7 = information.s7;
        current_task.s8 = information.s8;
        current_task.s9 = information.s9;
        current_task.s10 = information.s10;
        current_task.s11 = information.s11;
        
        current_task.a0 = information.a0;
        current_task.a1 = information.a1;
        current_task.a2 = information.a2;
        current_task.a3 = information.a3;
        current_task.a4 = information.a4;
        current_task.a5 = information.a5;
        current_task.a6 = information.a6;
        current_task.a7 = information.a7;

        current_task.t0 = information.t0;
        current_task.t1 = information.t1;
        current_task.t2 = information.t2;
        current_task.t3 = information.t3;
        current_task.t4 = information.t4;
        current_task.t5 = information.t5;
        current_task.t6 = information.t6;

        current_task.gp = information.gp;
        current_task.tp = information.tp;
        current_task.ra = information.ra;
        current_task.sp = information.ORIGIN_SP;
        current_task.sepc = information.sepc;
        current_task.sstatus = information.sstatus;
        //we do not save sscratch. Id like to keep it that way

        current_task.stval = stval;
    }

    //find a new task
    for(int i = 0; i < MAX_TASKS; i++){
        size_t next_task_index = (last_task_index + i + 1)% 1024;
        if(tasks[next_task_index].status == AVAILABLE){
            tasks[next_task_index].status = RUNNING;
            current_process_index = next_task_index;
            break;
        }
    }

    //load this task into memory
    uintptr_t new_page_table;
    {
        TASK *current_task = &tasks[current_process_index];

        information.s0 = current_task.s0;
        information.s1 = current_task.s1;
        information.s2 = current_task.s2;
        information.s3 = current_task.s3;
        information.s4 = current_task.s4;
        information.s5 = current_task.s5;
        information.s6 = current_task.s6;
        information.s7 = current_task.s7;
        information.s8 = current_task.s8;
        information.s9 = current_task.s9;
        information.s10 = current_task.s10;
        information.s11 = current_task.s11;
        
        information.a0 = current_task.a0;
        information.a1 = current_task.a1;
        information.a2 = current_task.a2;
        information.a3 = current_task.a3;
        information.a4 = current_task.a4;
        information.a5 = current_task.a5;
        information.a6 = current_task.a6;
        information.a7 = current_task.a7;

        information.t0 = current_task.t0;
        information.t1 = current_task.t1;
        information.t2 = current_task.t2;
        information.t3 = current_task.t3;
        information.t4 = current_task.t4;
        information.t5 = current_task.t5;
        information.t6 = current_task.t6;

        information.gp = current_task.gp;
        information.tp = current_task.tp;
        information.ra = current_task.ra;
        information.ORIGIN_SP = current_task.sp;
        information.sepc = current_task.sepc;
        information.sstatus = current_task.sstatus;
        //we do not save sscratch. Id like to keep it that way

        new_page_table = cast(uintptr_t)current_task.page_table;
    }

    //upload the new page table
    {
        //this should be somewhere in the kernel's memory, 
        //it should always be mini pages (I'm not gonna do megapages like I did with the kernel)
        uintptr_t table = cast(uintptr_t) new_page_table;
        PAGE_TABLE *kernel_entry = cast(PAGE_TABLE *)(((kernel_root_page_table.get_index((table >> 22)&0x3FF)) >> 10) << 12);
        uintptr_t physical_address = kernel_entry.get_index((table >> 12) & 0x3FF);
        physical_address = ((physical_address >> 10) << 12);

        reload_page_table(cast(void *)physical_address);
    }

    start_running:
    //set the timer (I try to do that at the end to make the timer more accurate)
    ROSSetTimer();

    return;
}
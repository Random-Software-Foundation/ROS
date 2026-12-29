module processes;

import video;
import cstdlib;
import dstdlib;
import kstdlib;
import pages;

extern(C):
@nogc:
nothrow:
@live:
@trusted:

//every single process in this kernel uses this API. 
//So the design needs to be EXTREMELY careful

//if a process is in HARDWARE, SOFTWARE or DEAD, then it cannot run
//if hardware, then you have to wait until hardware IO finishes
enum TASK_STATUS : size_t {
    AVAILABLE,  //Available to be scheduled by the scheduler
    RUNNING,    //Currently running according to the scheduler
    
    //I've made unavailibility into two distinct catagories
    //while it might be more reasonable to have one singular unavailable status,
    //  I placed it here for debugging purposes
    //  in actuallity its just one "UNAVAILIBLE" status
    //furthermore, the scheduler does not need to know why the process cannot execute, 
    //  it only needs to know that it cannot
    //  and no, making a debugging feature makes it easier for this scheduler to break
    //  I'm NOT adding it

    HARDWARE,   //Currently unavailable due to hardware
    SOFTWARE,   //Currently unavailable due to other software
    DEAD        //Currently dead: should not continue to execute, can be used to allocate another process
}

struct TASK{
    size_t ID;
    size_t status; //enumerated by process status
    void *page_table;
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
    size_t scause;

    size_t f0;
    size_t f1;
    size_t f2;
    size_t f3;
    size_t f4;
    size_t f5;
    size_t f6;
    size_t f7;
    size_t f8;
    size_t f9;
    size_t f10;
    size_t f11;
    size_t f12;
    size_t f13;
    size_t f14;
    size_t f15;
    size_t f16;
    size_t f17;
    size_t f18;
    size_t f19;
    size_t f20;
    size_t f21;
    size_t f22;
    size_t f23;
    size_t f24;
    size_t f25;
    size_t f26;
    size_t f27;
    size_t f28;
    size_t f29;
    size_t f30;
    size_t f31;

    size_t fcsr;
}

//A process typically has an ID of its position in the array
//however this may change and IDs will not always be exactly equal to its position in the array
__gshared TASK[1024] tasks;
__gshared const size_t MAX_TIME;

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

//null if no such task exists
//this will later be the interface of another file called ipc.d
void *ROSCreateIPC(size_t taskID);

/*
    These functions should only be used by the operating system. Therefore it should not be exposed by the OS
*/
private void ROSRunTask(size_t taskID);

private void ROSSetTimer();

//this is the scheduler
void ROSRunScheduler();
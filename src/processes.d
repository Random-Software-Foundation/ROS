//todo, I forgot there was more to pages.d (its so over)

module processes;

import video.d;
import cstdlib;
import dstdlib;
import kstdlib;
import pages;

extern(C):
@nogc:
nothrow:
@live:
@trusted:

struct PROCESS{
    size_t ID;
    size_t free; //0 if free, 1 if not free
    void *page_table;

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
}

//A process typically has an ID of its position in the array
__gshared PROCESS[1024] tasks;

//returns the ID of the task created or destroyed
size_t ROSCreateTask();

size_t ROSDestroyTask();

//null if no such task exists
void *ROSCreateIPC(size_t taskID);

//runs the task
void ROSRunTask(size_t taskID);
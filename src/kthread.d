module kthread;

extern(C):
@nogc:
nothrow:
@trusted:
@live:

void kernel_thread_cleanup(){
    ROSDestroyTask();
}

.section .text.boot
.global boot
.balign 16
boot:
    csrci sstatus, 2
    la sp, _stack_top

    //in kernel mode, we must have sscratch as null
    csrrw zero, sscratch, zero
    la t0, trap_handler
    csrrw t0, stvec, t0
    mv t0, zero

paging_setup:
    //not yet implemented lmao its so fried
goto_kernel:
    call kernel_setup

hang:
    wfi
    j hang
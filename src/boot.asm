.section .booting, "ax", @progbits
.global boot
.balign 16
boot:
    mv s0, a0
    mv s2, a1
    la sp, _boot_stack_top
paging_setup:
    mv a0, a1
    call set_page_table
    mv s1, a0

    //gets into paging
    la t0, _page_table_start
    srli t0, t0, 12
    li t1, (1 << 31)
    or t0, t0, t1

    sfence.vma zero, zero
    csrw satp, t0
    sfence.vma zero, zero

    call test_paging

    //no idea how it works after
    lui ra, %hi(goto_kernel)
    addi ra, ra, %lo(goto_kernel)
    ret

.section .text.goto_kernel
.balign 16
goto_kernel:
    mv a0, s0
    mv a1, s1
    mv a2, s2

    csrci sstatus, 2
    la sp, _stack_top

    //in kernel mode, we must have sscratch as null
    csrrw zero, sscratch, zero
    la t0, trap_handler
    csrrw t0, stvec, t0
    mv t0, zero

    call kernel_setup

hang:
    wfi
    j hang
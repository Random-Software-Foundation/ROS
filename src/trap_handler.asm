.section .text.trap_handler
/*
    note to future self: 
    when the kernel moves to paging in second stage kernel, 
    change sscratch for all threads to their respective page

    also remember to add guard pages. Please don't redo that bullshit you did on x86
*/
.global trap_handler
trap_handler:
    csrrw sp, sscratch, sp
    bne sp, zero, riscv_has_no_fucking_flags_I_would_have_been_able_to_do_this_in_less_lines_fuck_you_uc_berkely
    csrrw sp, sscratch, sp
    j riscv_has_no_fucking_flags_I_would_have_been_able_to_do_this_in_less_lines_fuck_you_uc_berkely

riscv_has_no_fucking_flags_I_would_have_been_able_to_do_this_in_less_lines_fuck_you_uc_berkely:
    //we have the kernel stack
    addi sp, sp, -144 //allocates 36 32-bit registers onto the stack
    sw  s0,     0(sp)
    sw  s1,     4(sp)
    sw  s2,     8(sp)
    sw  s3,     12(sp)
    sw  s4,     16(sp)
    sw  s5,     20(sp)
    sw  s6,     24(sp)
    sw  s7,     28(sp)
    sw  s8,     32(sp)
    sw  s9,     36(sp)
    sw  s10,    40(sp)
    sw  s11,    44(sp)

    sw  a0,     48(sp)
    sw  a1,     52(sp)
    sw  a2,     56(sp)
    sw  a3,     60(sp)
    sw  a4,     64(sp)
    sw  a5,     68(sp)
    sw  a6,     72(sp)
    sw  a7,     76(sp)

    sw  t0,     80(sp)
    sw  t1,     84(sp)
    sw  t2,     88(sp)
    sw  t3,     92(sp)
    sw  t4,     96(sp)
    sw  t5,     100(sp)
    sw  t6,     104(sp)

    sw  gp,     108(sp)
    sw  tp,     112(sp)
    sw  ra,     116(sp)

    //check if you are kernel
    csrrw sp, sscratch, sp
    bne sp, zero, what_the_fuck_man
    //if it is the kernel, swap back and then save stack pointer
    csrrw sp, sscratch, sp
    sw sp,      120(sp)
    j skip
what_the_fuck_man:
    //if it is NOT the kernel, swap back
    csrrw sp, sscratch, sp

    //move sscratch into a different register we saved
    csrrw a0, sscratch, a0

    //save the program stack pointer
    sw a0,      120(sp)
    csrrw a0, sscratch, a0
    
    //save control register
    csrrw a0, sepc, a0
    sw a0,      124(sp)
    csrrw a0, sepc, a0

    csrrw a0, sstatus, a0
    sw a0,      128(sp)
    csrrw a0, sstatus, a0

//yeah you kind of see why UC berkely is my Opp. Wisconsin Maddison is more sigma because they wrote OSTEP
skip:
    //reidentify sscratch (im too fried to figure out where sscratch was originally saved)
    //we'll save it twice
    csrrw a0, sscratch, a0
    sw a0,      132(sp)
    csrrw zero, sscratch, zero

    /*
        probably useless, explicit move anyways
        function HANDLE_INTERRUPT is:

        @extern(C)
        @nogc
        nothrow
        @system
        void HANDLE_INTERRUPT(size_t scause, size_t stval);
    */

    //is this how you do a one way set?
    csrrs a0, scause, zero
    csrrs a1, stval, zero

    //give extra information
    mv a2, sp

    call HANDLE_INTERRUPT

reverse_ops:
    //reidentify sscratch <- I think this is fine
    lw a0, 132(sp)
    csrrw a0, sscratch, a0

    //some instructions here are unnecessary, but it gives the program more aura
    lw a0, 128(sp)
    csrrw a0, sstatus, a0

    lw a0, 124(sp)
    csrrw a0, sepc, a0
    
    lw a0, 120(sp)
    /*
        okay, the fun part here is that the math here isnt THAT bad
        this is the stack pointer of some program, then we have to put it in sscratch
        if not (kernel), we put it in sp
    */
    csrrw sp, sscratch, sp
    mv a1, sp
    csrrw sp, sscratch, sp

    //at this point, we garuntee that the stack pointer is in sp
    //we can also garuntee that a0 and a1 hold two different things:
    //a0: holds the popped off sp address
    //a1: holds the sscratch (either 0: kernel or address)

    //if not kernel (if not zero)
    bne a1, zero, fun_part_because_of_saved_garuntees
    
    //if kernel
    mv sp, a0 //absolutely nothing happens
    csrrw zero, sscratch, zero //retain kernel state
    j cont

//that means that sscratch holds a potential pointer to a program
fun_part_because_of_saved_garuntees:
    //move a0 to sscratch
    csrrw a0, sscratch, a0
cont:
    //at this stage, i'm gonna say that we pretty much have no more dances left

    lw  s0,     0(sp)
    lw  s1,     4(sp)
    lw  s2,     8(sp)
    lw  s3,     12(sp)
    lw  s4,     16(sp)
    lw  s5,     20(sp)
    lw  s6,     24(sp)
    lw  s7,     28(sp)
    lw  s8,     32(sp)
    lw  s9,     36(sp)
    lw  s10,    40(sp)
    lw  s11,    44(sp)

    lw  a0,     48(sp)
    lw  a1,     52(sp)
    lw  a2,     56(sp)
    lw  a3,     60(sp)
    lw  a4,     64(sp)
    lw  a5,     68(sp)
    lw  a6,     72(sp)
    lw  a7,     76(sp)

    lw  t0,     80(sp)
    lw  t1,     84(sp)
    lw  t2,     88(sp)
    lw  t3,     92(sp)
    lw  t4,     96(sp)
    lw  t5,     100(sp)
    lw  t6,     104(sp)

    lw  gp,     108(sp)
    lw  tp,     112(sp)
    lw  ra,     116(sp)

//almost, we still need one check
//if the previous process is not the kernel, we need to swap
//if it is the kernel, we keep it

//reset early
addi sp, sp, 144

final_swap:
    csrrw sp, sscratch, sp
    //if previous process was kernel, we have to swap back
    beq sp, zero, swap

    //if not kernel, then we keep
    j finally
swap:
    csrrw sp, sscratch, sp

finally:
    sret 
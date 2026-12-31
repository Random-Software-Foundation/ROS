.section .text
.global get_gp
get_gp:
    mv a0, gp 
    ret

.global init_interrupts
init_interrupts:
    csrsi sstatus, 2
    return
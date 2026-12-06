.section .text.boot
.global boot
boot:
    la sp, _stack_top
    call kernel_setup

hang:
    wfi
    j hang
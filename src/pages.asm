.section .text
.global reload_tlb
reload_tlb:
    sfence.vma zero, zero
    ret
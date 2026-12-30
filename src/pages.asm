.section .text
.global reload_tlb
reload_tlb:
    sfence.vma zero, zero
    ret

.global reload_page_table
reload_page_table:
    srli t0, a0, 12
    li t1, (1 << 31)
    or t0, t0, t1

    sfence.vma zero, zero
    csrw satp, t0
    sfence.vma zero, zero
    ret

.section .text

.global loadPML4

loadPML4:
    movq %rdi, %cr3
    ret

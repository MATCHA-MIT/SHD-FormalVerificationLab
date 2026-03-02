.section .text
.global _start

_start:
    csrrw x0, 0x399, x0
    mret
    csrrw x0, 0x341, x0

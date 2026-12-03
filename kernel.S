.text
.global kernel_entry
kernel_entry:
    movz w3, #0x4752
    movk w3, #0x5355, lsl #16      // "RGUS" in little-endian RAM
    str w3, [x1]
    dsb sy
1:  wfe
    b 1b

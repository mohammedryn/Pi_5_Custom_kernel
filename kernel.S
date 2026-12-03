.text
.global kernel_entry
kernel_entry:
1:  wfe
    b 1b

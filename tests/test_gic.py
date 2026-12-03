from time import sleep
from qemu import boot

with boot() as words:
    for _ in range(50):
        enabled, priority = words(0x100314, 2)
        if enabled & (1 << 26) and priority >= 0x80:
            break
        sleep(0.02)
    else:
        raise AssertionError(f"GIC setup readback missing: {enabled:#x}, {priority:#x}")

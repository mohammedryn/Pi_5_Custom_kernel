"""An EL2 firmware entry must reach the kernel's physical RAM store."""
from time import sleep
from qemu import boot

with boot() as words:
    for _ in range(50):
        if words(0x100000, 1) == (0x53554752,):
            break
        sleep(0.02)
    else:
        raise AssertionError("kernel did not publish its entry marker")

"""The boot stage publishes a complete versioned slot in physical RAM."""
from time import sleep
from qemu import boot

with boot() as words:
    for _ in range(50):
        slot = words(0x100000, 16)
        if slot[:4] == (2, 0x53554752, 1, 1):
            break
        sleep(0.02)
    else:
        raise AssertionError(f"boot-stage record missing: {slot}")
    assert slot[4:6] == (0, 0) and slot[6:8] == slot[8:10]
    assert slot[10] > 0 and slot[11] == 2 and slot[14:16] == (0, 0)

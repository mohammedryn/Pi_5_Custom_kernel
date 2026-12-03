from time import sleep
from qemu import boot

with boot() as words:
    for _ in range(75):
        slot = words(0x100000, 16)
        if slot[:6] == (4, 0x53554752, 1, 2, 1, 0):
            break
        sleep(0.02)
    else:
        raise AssertionError(f"pre-fault heartbeat missing: {slot}")
    sleep(0.5)
    assert words(0x100000, 16) == slot
    assert words(0x100100, 1) == (0,), "a crash record was unexpectedly published"
    print("QEMU wrong vector base: heartbeat 1, no valid crash record")

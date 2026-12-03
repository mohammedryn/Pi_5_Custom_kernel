"""A writer can die leaving an odd sequence and an older payload."""
from time import sleep
from qemu import boot

with boot() as words:
    previous = None
    for _ in range(75):
        before, = words(0x100000, 1)
        slot = words(0x100000, 16)
        after, = words(0x100000, 1)
        if before == slot[0] == after == 4:
            previous = slot
        if before == slot[0] == after == 5:
            assert previous is not None and slot[1:] == previous[1:]
            print("QEMU incomplete update: sequence 5, retain last valid sequence 4")
            break
        sleep(0.02)
    else:
        raise AssertionError("writer did not stop during its second update")

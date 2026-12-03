from time import sleep
from qemu import boot

with boot() as words:
    for _ in range(75):
        record = words(0x100100, 16)
        if record[0] == 2:
            break
        sleep(0.02)
    else:
        raise AssertionError(f"unmapped load produced no crash record: {record}")
    assert record[1:4] == (0x200, 0x96000007, 0), record
    assert record[10:] == (1, 0, 0x105000, 0, 0x58454752, 1), record
    assert words(0x10000C, 3) == (2, 1, 0)
    print(f"QEMU translation fault: ESR={record[2]:#x}, FAR={record[12]:#x}")

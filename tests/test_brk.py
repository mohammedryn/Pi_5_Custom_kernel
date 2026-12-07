from pathlib import Path
import os
import re
from time import sleep
from qemu import boot

with boot() as words:
    for _ in range(75):
        record = words(0x100100, 6)
        if record[0] == 2:
            break
        sleep(0.02)
    else:
        raise AssertionError(f"EL2 crash record missing: {record}")
    pc = record[4] | (record[5] << 32)
    assert record[2:4] == (0xF2000432, 0), record
    build = Path(os.environ.get("BUILD", "build"))
    image = (build / "argus-pi5.img").read_bytes()
    assert image[pc - 0x80000:pc - 0x80000 + 4] == bytes.fromhex("40 86 20 d4")
    regs = words(0x100140, 64)
    values = [lo | (hi << 32) for lo, hi in zip(regs[::2], regs[1::2])]
    assert words(0x100104, 1) == (0x200,)
    assert words(0x100118, 1)[0] & 0xF == 9    # EL2h
    assert words(0x100120, 2) == words(0x100020, 2)
    assert tuple(regs[:2]) == words(0x100030, 2)  # Unchanged firmware x0
    assert values[1:5] == [0x100000, 2, 2, 4] and values[9] == 1
    dis = (build / "argus.dis").read_text()
    commit_call = re.search(r"^\s*([0-9a-f]+):[^\n]*\bbl\s+[^\n]*<mailbox_commit>", dis, re.M)
    assert commit_call, "image must call mailbox_commit before BRK"
    assert values[30:] == [int(commit_call[1], 16) + 4, 0x105000]
    print(f"QEMU BRK: vector +0x200, ESR={record[2]:#x}, ELR={pc:#x}, preserved SP={values[31]:#x}")
    assert words(0x100128, 6) == (0, 0, 0, 0, 0x58454752, 1)

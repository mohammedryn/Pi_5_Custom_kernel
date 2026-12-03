from pathlib import Path
import os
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
    image = (Path(os.environ.get("BUILD", "build")) / "argus-pi5.img").read_bytes()
    assert image[pc - 0x80000:pc - 0x80000 + 4] == bytes.fromhex("40 86 20 d4")

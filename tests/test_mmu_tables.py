from time import sleep
from qemu import boot
import os
from pathlib import Path
import re
import struct

build = Path(os.environ.get("BUILD", "build"))
layout = (build / "argus.map").read_text()
image = (build / "argus-pi5.img").read_bytes()

def table(name):
    address = int(re.search(rf"0x([0-9a-f]+)\s+{name}\b", layout)[1], 16)
    assert address % 4096 == 0
    return address, struct.unpack_from("<512Q", image, address - 0x80000)


_, l2 = table("mmu_l2")
l3_address, l3 = table("mmu_l3")
assert l2[0] == l3_address | 3 and not any(l2[1:])
assert not any(l3[:128]) and not any(l3[261:])
assert l3[128:256] == tuple(pa | 0x783 for pa in range(0x80000, 0x100000, 4096))
assert l3[256] == 0x0040000000100707   # Identity, XN, AttrIdx 1, RW
assert l3[257:261] == tuple(pa | 0x0040000000000703 for pa in range(0x101000, 0x105000, 4096))

with boot() as words:
    for _ in range(50):
        sctlr, = words(0x100300, 1)
        if sctlr & 0x5 == 0x5:
            break
        sleep(0.02)
    else:
        raise AssertionError(f"no post-switch SCTLR_EL2 sample: {sctlr:#x}")

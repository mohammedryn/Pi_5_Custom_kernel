"""Catch firmware/ELF/raw-image address mismatches."""
import os
import pathlib
import struct

build = pathlib.Path(os.environ.get("BUILD", "build"))
elf = (build / "argus.elf").read_bytes()
assert elf[:6] == b"\x7fELF\x02\x01" and struct.unpack_from("<H", elf, 18)[0] == 183
entry, phoff = struct.unpack_from("<QQ", elf, 24)
kind, _, offset, _, pa, size = struct.unpack_from("<IIQQQQ", elf, phoff)
assert kind == 1 and pa == entry == 0x80000 and size >= 4
assert (build / "argus-pi5.img").read_bytes() == elf[offset:offset + size]
config = pathlib.Path("config.txt").read_text().splitlines()
assert {"[pi5]", "kernel_address=0x80000", "kernel=argus-pi5.img",
        "arm_64bit=1", "enable_jtag_gpio=1", "os_check=0"} <= set(config)
ram = struct.unpack_from("<IIQQQQQ", elf, phoff + 56)
assert ram == (1, 6, 0, 0x100000, 0x100000, 0, 0x11000)
disassembly = (build / "argus.dis").read_text()
assert "tst\tx3, #0xffff" in disassembly.split("<kernel_entry>:")[0], "boot gate must include Aff1"

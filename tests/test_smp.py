from time import sleep
from qemu import boot

with boot() as words:
    first = [0] * 4
    current = first.copy()
    for _ in range(75):
        for core in range(4):
            address = 0x100000 + core * 64
            before, = words(address, 1)
            seq, magic, abi, marker, hb, _ = words(address, 6)
            after, = words(address, 1)
            if before == seq == after and seq and not seq & 1 and (magic, abi, marker) == (0x53554752, 1, 2):
                first[core] = first[core] or hb
                current[core] = hb
        if all(first) and all(now > start for now, start in zip(current, first)):
            print(f"QEMU core heartbeats advanced: {first} -> {current}")
            break
        sleep(0.02)
    else:
        raise AssertionError(f"four progressing core slots missing: {current}")

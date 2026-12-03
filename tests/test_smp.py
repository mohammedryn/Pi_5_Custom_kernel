from time import sleep
from qemu import boot
with boot() as words:
    first = [0] * 4
    for _ in range(75):
        slots = [words(0x100000 + core * 64, 6) for core in range(4)]
        for core, (seq, magic, abi, marker, hb, _) in enumerate(slots):
            if seq and not seq & 1 and (magic, abi, marker) == (0x53554752, 1, 2) and hb:
                first[core] = first[core] or hb
        if all(first) and all(slot[4] > start for slot, start in zip(slots, first)):
            print(f"QEMU core heartbeats advanced: {first} -> {[slot[4] for slot in slots]}")
            break
        sleep(0.02)
    else:
        raise AssertionError(f"four progressing core slots missing: {slots}")

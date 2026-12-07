"""Exercise the real AArch64 vectors, timer and scheduler in QEMU."""
from time import monotonic, sleep
from qemu import boot

with boot() as words:
    end = monotonic() + 5
    while words(0x100400, 1) != (0x31545241,):
        if monotonic() >= end:
            raise AssertionError(f"RT report never committed: {words(0x100400, 8)}")
        sleep(0.025)
    magic, hz, irq, preemptions, count, checksum = words(0x100400, 6)
    assert hz and irq == 26 and preemptions >= 16 and count == 16
    assert checksum == 0x970
    assert words(0x100800, 1) == (0,)
    samples = words(0x100418, count * 5)
    for index in range(count):
        mode, release, start, lock, finish = samples[index * 5 : index * 5 + 5]
        assert mode == (index >= count // 2)
        assert release <= start <= lock <= finish
        assert (finish - release >= hz // 1000) == (mode == 0)
    print(f"QEMU real timer INTID {irq}, {preemptions} preemptions; 8 misses without PI, 0 with PI")

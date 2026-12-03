"""The boot stage publishes a complete versioned slot in physical RAM."""
from time import sleep
from qemu import boot

with boot() as words:
    for _ in range(50):
        slot = words(0x100000, 16)
        if slot[:4] == (2, 0x53554752, 1, 1):
            break
        sleep(0.02)
    else:
        raise AssertionError(f"boot-stage record missing: {slot}")
    assert slot[4:6] == (0, 0) and slot[6:8] == slot[8:10]
    assert slot[10] > 0 and slot[11] == 2 and slot[14:16] == (0, 0)

    healthy = []
    for _ in range(75):
        before, = words(0x100000, 1)
        sample = words(0x100000, 16)
        after, = words(0x100000, 1)
        if before == sample[0] == after and before and not (before & 1) and sample[3] == 2:
            heartbeat, ticks, origin = [sample[i] | (sample[i+1] << 32) for i in (4, 6, 8)]
            if not healthy or heartbeat > healthy[-1][0]:
                healthy.append((heartbeat, ticks))
            assert heartbeat > 0 and ticks - origin >= slot[10] // 4
            if len(healthy) == 2:
                assert ticks - healthy[0][1] >= slot[10] // 4
                print(f"QEMU physical RAM: EL{slot[11]}, {slot[10]} Hz, heartbeat/ticks {healthy}")
                break
        sleep(0.02)
    else:
        raise AssertionError(f"heartbeat did not advance: {healthy}")

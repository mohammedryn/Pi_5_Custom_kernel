"""The opt-in stall stops after a complete first heartbeat."""
from time import sleep
from qemu import boot

with boot() as words:
    for _ in range(50):
        first = words(0x100000, 16)
        if first[:6] == (4, 0x53554752, 1, 2, 1, 0):
            break
        sleep(0.02)
    else:
        raise AssertionError(f"first heartbeat missing: {first}")
    sleep(0.65)
    last = words(0x100000, 16)
    assert last == first, f"stalled record changed: {first} -> {last}"
    print("QEMU stall: stable valid sequence 4, marker 2, heartbeat 1 for 650 ms")

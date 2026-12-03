import os
from time import sleep
from qemu import boot

with boot() as words:
    for _ in range(50):
        enabled, priority = words(0x100314, 2)
        if enabled & (1 << 26) and priority >= 0x80:
            break
        sleep(0.02)
    else:
        raise AssertionError(f"GIC setup readback missing: {enabled:#x}, {priority:#x}")
    if os.environ.get("EXPECT_UNROUTED"):
        sleep(0.55)
        assert words(0x100308, 1) == (0,)
        marker, heartbeat = words(0x10000c, 2)
        assert marker == 2 and heartbeat >= 2
        print("QEMU unrouted timer: no IRQ acknowledgment, polling heartbeat still advances")
        raise SystemExit(0)
    for _ in range(50):
        iar, = words(0x100308, 1)
        if iar & 0x3ff == 26:
            print(f"QEMU IRQ: IAR={iar:#x} selects physical EL2 timer INTID 26")
            break
        sleep(0.02)
    else:
        raise AssertionError(f"timer vector did not acknowledge INTID 26: IAR={iar:#x}")

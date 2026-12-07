import os
import subprocess
command = [os.environ.get("QEMU", "qemu-system-aarch64"), "-M", "raspi4b",
           "-kernel", os.environ["ARGUS_UART_IMAGE"], "-display", "none",
           "-serial", "stdio", "-monitor", "none"]
try:
    subprocess.run(command, stdout=subprocess.PIPE, check=True, timeout=2)
except subprocess.TimeoutExpired as error:
    assert error.stdout == b"EH", error.stdout
else:
    raise AssertionError("Guest exited instead of remaining in the heartbeat loop")

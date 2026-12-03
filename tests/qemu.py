"""Read emulated physical RAM through QMP while the guest runs."""
import json
import os
import re
import subprocess
from contextlib import contextmanager
from pathlib import Path


@contextmanager
def boot():
    image = Path(os.environ.get("BUILD", "build")) / "argus-pi5.img"
    command = [os.environ.get("QEMU", "qemu-system-aarch64"),
               "-M", "raspi4b", "-kernel", str(image),
               "-display", "none", "-serial", "none", "-qmp", "stdio"]
    with subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          text=True) as qemu:
        def read():
            line = qemu.stdout.readline()
            if not line:
                raise RuntimeError("QEMU closed its monitor")
            return json.loads(line)

        def request(command, **args):
            print(json.dumps({"execute": command, "arguments": args}),
                  file=qemu.stdin, flush=True)
            reply = read()
            while "event" in reply:
                reply = read()
            return reply["return"]

        def words(address, count):
            contents = request("human-monitor-command", **{
                "command-line": f"xp /{count}wx {address:#x}"})
            values = tuple(int(word, 16) for word in re.findall(r"\b0x[0-9a-f]+", contents))
            assert len(values) == count, contents
            return values

        try:
            assert "QMP" in read()
            request("qmp_capabilities")
            assert request("query-status")["running"]
            yield words
        finally:
            qemu.kill()

"""Check that the opt-in build has the sender and its no-wait branch."""
from pathlib import Path
import os
import re

dis = (Path(os.environ.get("BUILD", "build/dcc")) / "argus.dis").read_text()
assert re.search(r"mrs\s+x10, mdccsr_el0.*\n.*tbnz\s+w10, #29, .*\n.*msr\s+dbgdtrtx_el0, x9", dis)
assert re.search(
    r"dsb\s+sy.*\n.*mov\s+w1, #0x2.*\n.*str\s+w1, \[x0\].*\n.*dsb\s+sy.*\n"
    r".*mov\s+w2, w3.*\n.*add\s+x3, x0, #0x140.*\n.*mrs\s+x1, mdccsr_el0.*\n"
    r".*tbnz\s+w1, #29, .*\n.*msr\s+dbgdtrtx_el0, x2.*\n"
    r".*cmp\s+x0, x3.*\n.*b.eq\s+.*\n.*ldr\s+w2, \[x0\], #4",
    dis,
), "DCC must send the committed crash record and wait for each word to be read"

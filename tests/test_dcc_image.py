"""Check that the opt-in build has the sender and its no-wait branch."""
from pathlib import Path
import re

dis = Path("build/dcc/argus.dis").read_text()
assert re.search(r"mrs\s+x10, mdccsr_el0.*\n.*tbnz\s+w10, #29, .*\n.*msr\s+dbgdtrtx_el0, x9", dis)

import json
import math
import subprocess
import sys

rows = [
    dict(setup="fixture", kind="normal_boot", case="healthy", run_id=n, outcome="pass")
    for n in range(10000)
]
rows += [
    dict(setup="fixture", kind="injected_fault", case="brk", run_id=1, outcome="fail"),
    dict(setup="fixture", kind="recovery", case="brk", run_id=1, outcome="indeterminate"),
]
result = subprocess.check_output([sys.executable, "tools/summarize_runs.py"], text=True,
                                 input="\n".join(map(json.dumps, rows)))
normal, injected, recovery = json.loads(result)
assert normal["pass"] == 10000 and math.isclose(normal["upper_failure_95"], 0.00029952835977664627)
assert injected["fail"] == 1 and injected["upper_failure_95"] is None
assert recovery["indeterminate"] == 1 and recovery["upper_failure_95"] is None

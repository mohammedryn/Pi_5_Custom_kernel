"""Summarize classified bench run JSONL from stdin."""
import json
from math import expm1, log
import sys

KINDS = {"normal_boot", "injected_fault", "recovery"}
OUTCOMES = ("pass", "fail", "indeterminate")


def summarize(rows):
    groups = {}
    seen = set()
    for row in rows:
        setup, kind, case = (row[field] for field in ("setup", "kind", "case"))
        outcome = row["outcome"]
        run = (setup, kind, case, row["run_id"])
        if kind not in KINDS or outcome not in OUTCOMES or run in seen:
            raise ValueError(f"invalid or duplicate result: {run!r} {outcome!r}")
        seen.add(run)
        counts = groups.setdefault((setup, kind, case), dict.fromkeys(OUTCOMES, 0))
        counts[outcome] += 1

    for (setup, kind, case), counts in groups.items():
        passed = counts["pass"]
        complete = passed and not (counts["fail"] or counts["indeterminate"])
        yield dict(setup=setup, kind=kind, case=case, **counts,
                   upper_failure_95=-expm1(log(0.05) / passed) if complete else None)


if __name__ == "__main__":
    print(json.dumps(list(summarize(json.loads(line) for line in sys.stdin if line.strip())), indent=2))

"""Turn the output of scripts/check.sh into the demo data read by the UI."""

import json
import re
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT / ".build"
PLAN_RUNS = {"dev": "dev_private_and_low_cost", "prod": "prod_profile_loads"}

tests, plans, versions = [], {}, {}
for name in ("dev", "prod", "guards"):
    for line in (BUILD / f"{name}.jsonl").read_text().splitlines():
        event = json.loads(line)
        if event["type"] == "version":
            versions["terraform"] = event["terraform"]
        elif event["type"] == "test_run" and event["test_run"]["progress"] == "complete":
            run = event["test_run"]
            tests.append({"file": run["path"], "run": run["run"], "status": run["status"]})
        elif event["type"] == "test_plan" and event.get("@testrun") == PLAN_RUNS.get(name):
            plans[name] = [
                {"address": r["address"], "type": r["type"], "actions": r["change"]["actions"]}
                for r in event["test_plan"]["resource_changes"]
                if r["mode"] == "managed"
            ]

ansible = []
log = BUILD / "ansible.log"
if log.exists():
    step = None
    for line in log.read_text().splitlines():
        if line.startswith("### "):
            step = line[4:]
        elif recap := re.match(r"localhost\s+:\s+ok=(\d+)\s+changed=(\d+).*failed=(\d+)", line):
            ok, changed, failed = map(int, recap.groups())
            ansible.append({"step": step, "ok": ok, "changed": changed, "failed": failed})

if set(plans) != set(PLAN_RUNS):
    raise SystemExit("missing simulated plan in .build/")
data = {
    "simulated": True,
    "generated_at": datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC"),
    "versions": versions,
    "plans": plans,
    "terraform_tests": tests,
    "ansible_runs": ansible,
}
(ROOT / "ui/data/evidence.json").write_text(json.dumps(data, indent=1) + "\n")
print(f"wrote ui/data/evidence.json ({len(tests)} test runs, {len(ansible)} ansible plays)")

# Overlord QA bots

Simulated playtesting: bots drive the real game through mouse and key events, watch invariants all the
time, and write a report. Plan and coverage: `production/qa/qa-team-plan.md`.

```
# UI scenarios need a display (xvfb) so screenshots can be taken
xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 \
  -s tests/qa/qa_run.gd -- --scenario=all --out=build/qa --shots --strict
# Soak: headless, no screenshots, about 3 s per game day
godot --headless --path . -s tests/qa/qa_run.gd -- --scenario=soak --days=10 --seeds=3 --out=build/qa --strict
```

Scenarios: `playthrough`, `panels`, `crowd`, `soak`, `all`. Output: `<out>/report-<window>-<scenario>/report.md`
and `report.json`, screenshots in `<out>/shots/`.

`--strict` exits 1 on any major or blocker finding whose key is not in `known_issues.json`.
When a bug is fixed, delete its key from `known_issues.json` so it cannot come back unnoticed.
A step the bot cannot do (a button missing, covered or off screen) is itself a finding.

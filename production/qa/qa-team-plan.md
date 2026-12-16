# QA Team Plan: simulated QA bots

Harness: `tests/qa/` (`qa_run.gd` entry, `qa_scenarios.gd`, `qa_watch.gd`, `qa_soak.gd`, `qa_report.gd`). Bots drive the real UI with clicks, keys and drags. A step the bot cannot do is itself a finding.

## Coverage
- **playthrough**: tabs, dig drag, paint zone, hire, build, furnish, click/box select, move order, control groups, game menu Save/Load/Resume, Esc soft-lock.
- **panels**: Crew window tabs, Esc/tab switching, Wall/Door/Trap tool pick, zone select/delete, help.
- **crowd**: 8 crew box-selected and sent to one cell.
- **soak**: base built via services, N days with injected raids (burglar, spy, watchman).

## Invariants (qa_watch.gd)
- UI (every `look`): panel off-screen (major); outer panels overlap, modal HelpPanel/GameMenu exempt (major); button narrower than text (major); button outside its panel (major); clipped label (minor).
- Sim (every 0.5 game-s): script/engine error in log (blocker); crew or intruder inside solid furniture (major); crew on non-walkable cell (major); walker still 90 s or intruder 150 s (major); crew stacked under 0.2 cell for 20 s (major); duplicate crew name (major); coin below -500 or supplies below 0 (major).
- Soak only: raid unresolved 900 s, all crew idle 420 s with open jobs, object-count leak (all major); crew starving 300 s (minor).

## Severity
- blocker: engine/script error. major: broken or unusable behaviour, failed bot step. minor: cosmetic or balance signal. `--strict` exits 1 on any new major or blocker.

## Baseline (`tests/qa/known_issues.json`)
- A list of finding keys accepted as known. Known keys are tagged "(known)" and do not fail the run. Anything else at major or worse fails it.
- **Rule: a finding fixed in code must be removed from the baseline in the same change.** A stale key would hide a regression of that bug.
- Adding a key needs a bug entry in `production/qa/bugs-found-by-qa-bots.md`.

## Evidence given
- UI and Visual/Feel: `--shots` screenshots, copied to `production/qa/evidence/` to be retained (build/ is not evidence). Visual/Feel still needs lead sign-off.
- Logic: soak invariants (state, economy, AI stuck checks) supplement, not replace, gdUnit4 tests in `tests/unit/`.
- Integration: playthrough counts as a documented playtest.

## Cadence
- Per PR: playthrough + panels + crowd, with `--shots --strict`, at 1280x720 and 1024x600.
- Nightly: `--scenario=soak --days=10 --seeds=3`.

## Gaps (not covered)
- Door, trap and barrier interaction by clicks (only tool pick and hover).
- Prisoner screen.
- Combat feel and raid fights as seen by a player.
- Audio.
- Controller input, other resolutions, save compatibility between builds.

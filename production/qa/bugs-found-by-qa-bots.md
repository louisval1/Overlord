# Bugs found by QA bots

Source: baseline `tests/qa/known_issues.json`, run seed 1, 1280x720 report. Causes marked "verified" were read in code; the rest are hypotheses. Remove the baseline key when a bug is fixed.

## QA-001 Game loads paused after Load from the menu
- Severity: S3. Keys: `step:playthrough:a game loaded from a menu save...`, `...the game is running again, not stuck paused`.
- Repro: play, Esc, Save, Esc, Load.
- Expected: the game resumes at the speed it was running. Actual: clock speed index is 0 until the player unpauses.
- Cause (verified): `src/ui/game_menu.gd` Save does `save_requested.emit()` before `close()`. `open()` has already set speed 0, and `save_game.gd:60` stores `clock.speed()`, so 0 is saved. Fix: save `_speed_before`, or close first.

## QA-002 Input action `tool_remove` does not exist
- Severity: S3. Key: `engine-error:The InputMap action "tool_remove"...` (38 hits).
- Repro: any key or click reaching `Main._unhandled_input`.
- Expected: no error. Actual: error on each event.
- Cause (verified): `src/main.gd:405` tests `&"tool_remove"`. `src/core/input/input_setup.gd` DEFAULT_BINDINGS defines no such action (it has `tool_resize`, `zone_delete`). Fix: remove the branch, or add the binding.

## QA-003 Crew window rebuild errors on funds change
- Severity: S2. Keys: two `engine-error:Parent node is busy...` (10 hits).
- Repro: hire crew, then let the crew build a zone (coin is spent).
- Expected: no error. Actual: `remove_child()` and `add_child()` fail, so the recruit list may be left partial.
- Cause (verified in part): `Wallet.spend` emits `funds_changed`, which calls `StaffPanel._refresh_recruitment`, which runs `_clear` and `add_child` on `_recruit_page` (`staff_panel.gd:224,246,376`). Godot rejects this while the parent is being modified, so the refresh is re-entrant. Not verified: which caller. Fix: refresh deferred and coalesced, and skipped while the panel is closed.

## QA-004 Clicking a toolbar button box-selects crew
- Severity: S3. Key: `click-selects-crew:hud-button-release`.
- Repro: Select tool, hire 2 crew, click any toolbar tab.
- Expected: the selection is unchanged. Actual: crew get selected.
- Cause (verified): `Main._input` calls `_command_box_release` on every left release. It measures from `_press_screen`, which is only set on map presses (`main.gd:355`, initial (0,0)). A stale press point far from the button makes a box over the crew. Fix: ignore releases not preceded by a map press.

## QA-005 HUD panels overlap
- Severity: S4 (top bar), S3 (palette). Keys: `ui-overlap:1280x720` and `1024x600:Hud/Root/TopBar+Root/RightDock/InfoPanel`; `ui-overlap:1024x600:Root/RightDock/BarrierPalette+Root/ToolbarArea/Toolbar`.
- Repro: start a game at that size.
- Expected: no overlap. Actual: the top bar overlaps the info panel by 4 px (270 px wide); the barrier palette overlaps the toolbar at 1024x600.
- Cause: top bar part verified. Docks start at fixed `TOP_BAR_CLEAR = 68` (`hud.gd:49`) while the bar height comes from its content, so 4 px overlap. Palette/toolbar not verified. See screenshots in `build/qa-*/shots/`.

## QA-006 Crew stand inside the hearth and stack
- Severity: S3. Keys: `unit-in-furniture:crew:hearth`, `units-stacked:crew`.
- Repro: crowd scenario (8 crew sent to one cell), or kitchen use.
- Expected: crew on free cells, spread out. Actual: crew inside the solid hearth cell, or piled on one spot.
- Cause (not verified): `furniture.json` marks hearth `"solid": true` (verified), so the watcher is right that no crew should stand there. Likely the crew's use or destination cell is inside the footprint, and arrival has no spreading. Needs pathing owner investigation.

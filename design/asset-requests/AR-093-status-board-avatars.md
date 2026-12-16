# AR-093: Agent status board avatars (hooded figures by department, five states)

- **Status:** delivered
- **Priority:** P1 (Louis asked for these to replace the board's placeholder vector avatars)
- **Intended use:** The local agent status board (`tools/status-board/index.html`) shows one avatar per studio agent role on a 56 x 64 px card slot, coloured by department. Today it draws a flat SVG hood. Replace with Undercroft-style illustrated avatars: a hooded guild figure (same family as the Runner and crew portraits, AR-061), one per department colour, in five states.
- **Dimensions:** 112 x 128 px (2x of the 56 x 64 slot), PNG, centred figure with about 6 px padding. Also deliver each at 56 x 64 (`_1x`).
- **Grid footprint:** n/a
- **Perspective:** 2D front-facing bust to waist, slight three-quarter pose, consistent light from upper left
- **Color palette:** soot black `#1A1A1F` and wet slate `#2A2F36` for cloak shadow, candle gold `#E0A84A` for eyes and trims. Department cloak colours (the board's existing ones): leadership gold `#d9a441`, art/audio/UX magenta `#c76fa3`, QA green `#6fae6a`, narrative/writing purple `#a98bd0`, programming/tech blue `#6f9bc8`, design orange `#d0834f`, default/other grey-brown `#8a7d6c`, main session cream `#e8dcc8`. Codex ("Jarvis") gets a distinct verdigris `#4F8A7B` cloak with a small gold circuit-sigil on the hood so it reads as the art partner. Keep colours muted to sit on the board's dark brown background (`#0e0b09` to `#1c1612`).
- **Transparency:** transparent background, soft dark outline, no baked drop shadow
- **File format:** PNG
- **Deliver to:** `assets/ui/status_board/avatars/<dept>_<state>.png` and `<dept>_<state>_1x.png`
- **Variants / states:** 9 sets (`leadership`, `art`, `qa`, `narrative`, `tech`, `design`, `default`, `main`, `codex`) x 5 states = 45 images (+45 at 1x). States: `idle` (eyes dim, hood slightly down, drained colour; the board already fades it), `working` (eyes bright gold, hands busy, a small tool or quill in hand), `thinking` (eyes bright, one hand to chin, small violet ellipsis-like glints allowed), `waiting` (alert, raised hand waving for attention, small red `#8A3B2E` exclamation mark nearby), `done` (relaxed, small verdigris check-mark glint). A contact sheet `contact-sheet.png` showing all 45 on the board's dark background.
- **References (original only):** `assets/ui/portraits/` (AR-061), `assets/models/units/crew/` Runner look, `design/design-bible.md` §14.
- **Notes:** The role glyph emoji stays drawn by the board on top at the bottom of the card, so leave the lower chest area calm. Eyes must stay readable at 56 x 64. Files only; I will wire them into the board with an automatic fall-back to the old SVG when a file is missing.

Delivered 2026-12-16. All 45 avatars at 112 x 128 and 56 x 64, plus contact-sheet.png. Verified PNG dimensions and transparent corners. Board integration left to Louis.

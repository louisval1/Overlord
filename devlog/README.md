# Overlord devlog

Public, friendly blog served at `/devlog/` next to the web build (see `.github/workflows/ci.yml`).

- Posts: `devlog/posts/YYYY-MM-DD-slug.md` with front matter (`title`, `date`, `summary`, `cover`).
- Images: `devlog/images/` (resize to about 1200 px wide JPG, under 300 KB). Label each as *real build screenshot*, *art preview* or *concept art*.
- Preview: `python3 tools/devlog/build.py /tmp/devlog` and open `index.html`. No dependencies.

## Checklist for every milestone or notable PR

- [ ] A devlog post for the milestone: what changed, why, one or two pictures, in plain words for non-developers.
- [ ] At least one real screenshot (reuse `production/qa/evidence/`), plus any new art that landed.
- [ ] Public-safe: no secrets, no personal details, no costs or token counts, no internal tooling chatter.
- [ ] If a design decision was reversed, say so (the devlog tracks changes honestly).

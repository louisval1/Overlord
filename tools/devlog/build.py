#!/usr/bin/env python3
"""Build the Overlord devlog (static HTML, no dependencies).

Usage: python3 tools/devlog/build.py [OUT_DIR]   (default build/web/devlog)
Posts live in devlog/posts/*.md, images in devlog/images/.
Post format: a front-matter block (title, date, summary, cover), then Markdown:
headings, paragraphs, bullet lists, **bold**, *italic*, [links](url),
![alt](image.jpg "caption") figures and > quotes.
"""
import html, re, shutil, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "devlog"
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "build/web/devlog"
SITE = "Overlord: The Undercroft devlog"

CSS = """
:root{--bg:#14110f;--card:#1e1915;--ink:#e9dfd0;--dim:#a39683;--gold:#e0a944;--teal:#4fb3a9}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font:18px/1.65 Georgia,serif}
a{color:var(--gold)}header{border-bottom:1px solid #3a3027;padding:1.2rem 1rem;text-align:center}
header a{color:var(--ink);text-decoration:none;font-size:1.5rem;letter-spacing:.04em}
header small a{font-size:inherit;letter-spacing:0}header small{display:block;color:var(--dim);font-size:.85rem;font-family:system-ui,sans-serif}
main{max-width:760px;margin:0 auto;padding:1.5rem 1rem 4rem}
h1,h2,h3{line-height:1.25;font-family:system-ui,sans-serif}h2{margin-top:2.2rem;color:var(--gold)}
.meta{color:var(--dim);font:.85rem system-ui,sans-serif}
figure{margin:1.6rem 0}figure img{width:100%;border-radius:6px;border:1px solid #3a3027;display:block}
figcaption{color:var(--dim);font:.85rem system-ui,sans-serif;margin-top:.4rem;text-align:center}
blockquote{margin:1rem 0;padding:.2rem 1rem;border-left:3px solid var(--teal);color:var(--dim)}
.card{background:var(--card);border:1px solid #3a3027;border-radius:8px;margin:1.2rem 0;overflow:hidden}
.card a{display:block;color:inherit;text-decoration:none}.card img{width:100%;height:220px;object-fit:cover;display:block}
.card div{padding:.8rem 1rem}.card h2{margin:.2rem 0;font-size:1.3rem}.card p{margin:.3rem 0;color:var(--dim)}
footer{text-align:center;color:var(--dim);font:.8rem system-ui,sans-serif;padding:2rem 1rem}
"""

def inline(s):
    s = html.escape(s, quote=False)
    s = re.sub(r"\*\*(.+?)\*\*", r"<strong>\1</strong>", s)
    s = re.sub(r"(?<!\*)\*(?!\*)(.+?)\*(?!\*)", r"<em>\1</em>", s)
    s = re.sub(r"`(.+?)`", r"<code>\1</code>", s)
    return re.sub(r"\[(.+?)\]\((.+?)\)", r'<a href="\2">\1</a>', s)

def render(md):
    out, lst, para = [], False, []
    def flush():
        nonlocal para
        if para: out.append("<p>%s</p>" % inline(" ".join(para))); para = []
    def endlist():
        nonlocal lst
        if lst: out.append("</ul>"); lst = False
    for line in md.splitlines():
        t = line.strip()
        m = re.match(r'!\[(.*?)\]\((\S+?)(?:\s+"(.*?)")?\)$', t)
        if not t: flush(); endlist()
        elif m:
            flush(); endlist()
            cap = "<figcaption>%s</figcaption>" % inline(m[3]) if m[3] else ""
            out.append('<figure><img src="../images/%s" alt="%s" loading="lazy">%s</figure>'
                       % (m[2], html.escape(m[1]), cap))
        elif t.startswith("#"):
            flush(); endlist(); n = len(t) - len(t.lstrip("#"))
            out.append("<h%d>%s</h%d>" % (n + 1, inline(t[n:].strip()), n + 1))
        elif t.startswith("- "):
            flush()
            if not lst: out.append("<ul>"); lst = True
            out.append("<li>%s</li>" % inline(t[2:]))
        elif t.startswith("> "): flush(); endlist(); out.append("<blockquote>%s</blockquote>" % inline(t[2:]))
        else: endlist(); para.append(t)
    flush(); endlist()
    return "\n".join(out)

def page(title, body, depth_prefix="", desc=""):
    return f"""<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>{html.escape(title)}</title>
<meta name="description" content="{html.escape(desc)}"><style>{CSS}</style></head><body>
<header><a href="{depth_prefix}index.html">Overlord: The Undercroft</a><small>A dungeon-builder devlog &middot; <a href="{depth_prefix}../">play the latest build</a></small></header>
<main>{body}</main><footer>Work in progress. Screenshots can show older builds (for example, lamp oil is gone now) and art may change.</footer></body></html>"""

def parse(p):
    txt = p.read_text(encoding="utf-8")
    _, fm, body = txt.split("---", 2)
    meta = dict(l.split(":", 1) for l in fm.strip().splitlines())
    return {k: v.strip() for k, v in meta.items()}, body, p.stem

def main():
    posts = sorted((parse(p) for p in (SRC / "posts").glob("*.md")), key=lambda x: x[0]["date"], reverse=True)
    if OUT.exists(): shutil.rmtree(OUT)
    (OUT / "posts").mkdir(parents=True)
    shutil.copytree(SRC / "images", OUT / "images")
    cards = []
    for meta, body, slug in posts:
        head = f'<h1>{html.escape(meta["title"])}</h1><p class="meta">{meta["date"]}</p>'
        (OUT / "posts" / f"{slug}.html").write_text(
            page(meta["title"] + " | " + SITE, head + render(body), "../", meta.get("summary", "")), encoding="utf-8")
        cards.append(f'<div class="card"><a href="posts/{slug}.html"><img src="images/{meta["cover"]}" alt="">'
                     f'<div><span class="meta">{meta["date"]}</span><h2>{html.escape(meta["title"])}</h2>'
                     f'<p>{html.escape(meta.get("summary", ""))}</p></div></a></div>')
    intro = ("<h1>The devlog</h1><p>Overlord is a dungeon builder about running a thieves' guild in the catacombs "
             "under a merchant city. This is where we show how it is coming together, one step at a time, "
             "with screenshots and art as we go.</p>")
    (OUT / "index.html").write_text(page(SITE, intro + "\n".join(cards), "", "Devlog for Overlord: The Undercroft"), encoding="utf-8")
    print(f"devlog: {len(posts)} posts -> {OUT}")

main()

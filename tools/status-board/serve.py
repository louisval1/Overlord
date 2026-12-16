#!/usr/bin/env python3
"""Overlord agent status board (local, free, stdlib only).

Reads the feed written by .claude/hooks/status-event.sh
(production/session-state/agent-events.jsonl) and serves a small avatar page.

    python tools/status-board/serve.py            # http://127.0.0.1:8765
    python tools/status-board/serve.py --demo     # fake activity, to see the look

Listens on 127.0.0.1 only. Observation only: it never writes to the project.
"""
import json, os, sys, time, random, re, threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
FEED = os.path.join(ROOT, "production", "session-state", "agent-events.jsonl")
AGENTS_DIR = os.path.join(ROOT, ".claude", "agents")
CLOUD = os.path.join(ROOT, "production", "session-state", "cloud-threads.json")
CLOUD_STALE = 15 * 60   # seconds before the cloud snapshot is flagged as old
AR_README = os.path.join(ROOT, "design", "asset-requests", "README.md")
HOT, RECENT, DONE_SHOW = 25, 90, 120   # seconds
DEMO = "--demo" in sys.argv
PORT = int(os.environ.get("PORT", "8765"))

def roster():
    try:
        return sorted(f[:-3] for f in os.listdir(AGENTS_DIR) if f.endswith(".md"))
    except OSError:
        return []

def read_events(limit=3000):
    try:
        with open(FEED, "r", encoding="utf-8", errors="replace") as f:
            lines = f.readlines()[-limit:]
    except OSError:
        return []
    out = []
    for ln in lines:
        try:
            out.append(json.loads(ln))
        except ValueError:
            pass
    return out

def codex_counts():
    counts = {}
    try:
        with open(AR_README, encoding="utf-8") as f:
            for ln in f:
                m = re.match(r"^\| (AR-\d+) \|.*\| ([^|]+) \|\s*$", ln)
                if m:
                    s = re.split(r"[ :(]", m.group(2).strip())[0]
                    if s == "in":
                        s = "in progress"
                    counts[s] = counts.get(s, 0) + 1
    except OSError:
        pass
    return counts

def cloud_threads(now):
    """Cloud project threads, from a snapshot file that the project's Claude writes
    (production/session-state/cloud-threads.json). Observation only."""
    try:
        with open(CLOUD, encoding="utf-8") as f:
            d = json.load(f)
    except (OSError, ValueError):
        return {"present": False, "threads": [], "age": None}
    upd = int(d.get("updated", 0))
    out = []
    for t in d.get("threads", []):
        st = t.get("state", "done")
        last = int(t.get("last", 0))
        if st == "done" and now - last > 3600:
            continue    # finished over an hour ago: leave it off the board
        out.append({"name": str(t.get("title", "thread"))[:80], "kind": "cloud",
                    "state": {"working": "working", "blocked": "waiting"}.get(st, "done"),
                    "doing": str(t.get("detail", ""))[:120], "tools": 0, "elapsed": None,
                    "age": max(0, int(now - last)) if last else None})
    return {"present": True, "threads": out, "age": int(now - upd) if upd else None,
            "stale": bool(upd) and now - upd > CLOUD_STALE}

def describe(ev):
    tool, file_ = ev.get("tool", ""), ev.get("file", "")
    verbs = {"Read": "reading", "Grep": "searching", "Glob": "searching", "Write": "writing",
             "Edit": "editing", "Bash": "running a command", "PowerShell": "running a command",
             "WebSearch": "searching the web", "WebFetch": "reading a web page", "Agent": "calling a specialist"}
    if not tool:
        return "working"
    v = verbs.get(tool, "using " + tool)
    return f"{v} {file_}".strip() if file_ else v

def build_state(now=None):
    now = now or time.time()
    ents = {}
    def ent(name, kind):
        return ents.setdefault(name, {"name": name, "kind": kind, "state": "idle", "doing": "", "tools": 0,
                                      "since": None, "last": 0, "open": 0})
    for n in roster():
        ent(n, "agent")
    ent("main", "main")
    for ev in read_events():
        t, e = ev.get("t", 0), ev.get("event", "")
        who = ev.get("agent") or "main"
        a = ent(who, "agent" if who != "main" else "main")
        if e == "SubagentStart":
            a.update(open=a["open"] + 1, since=t, tools=0, state="thinking", doing="starting up", last=t)
        elif e == "SubagentStop":
            a["open"] = max(0, a["open"] - 1)
            a.update(state="done", doing="finished", last=t)
        elif e == "PreToolUse":
            a.update(state="working", doing=describe(ev), last=t, tools=a["tools"] + 1)
            if a["since"] is None:
                a["since"] = t
        elif e == "Notification":
            m = ent("main", "main")
            m.update(state="waiting", doing="waiting for you" if ev.get("note") != "idle_prompt" else "waiting for your next message", last=t)
        elif e == "Stop":
            m = ent("main", "main")
            m.update(state="done", doing="turn finished", last=t)
        elif e == "SessionStart":
            m = ent("main", "main")
            m.update(state="thinking", doing="session started", last=t, since=t, tools=0)
    out = []
    for a in ents.values():
        age = now - a["last"] if a["last"] else None
        s = a["state"]
        if age is None:
            s = "idle"
        elif s == "working" and age > HOT:
            s = "thinking" if age < RECENT else "idle"
        elif s == "thinking" and age > RECENT and not a["open"]:
            s = "idle"
        elif s == "done" and age > DONE_SHOW:
            s = "idle"
        elif s == "waiting":
            pass
        if s == "idle":
            a["doing"] = ""
        a["state"] = s
        a["age"] = None if age is None else int(age)
        a["elapsed"] = int(now - a["since"]) if a["since"] and s in ("working", "thinking", "waiting") else None
        out.append(a)
    order = {"working": 0, "waiting": 1, "thinking": 2, "done": 3, "idle": 4}
    out.sort(key=lambda a: (order[a["state"]], a["kind"] != "main", a["name"]))
    return {"now": int(now), "cloud": cloud_threads(now), "entities": out, "codex": codex_counts(), "demo": DEMO,
            "feed": os.path.exists(FEED)}

def demo_loop():
    """Append believable fake events so the board can be previewed."""
    os.makedirs(os.path.dirname(FEED), exist_ok=True)
    cast = ["creative-director", "ux-designer", "ui-programmer", "godot-gdscript-specialist", "qa-tester", "producer", "art-director"]
    tools = [("Read", "GDD.md"), ("Grep", ""), ("Edit", "crew_panel.gd"), ("Write", "menu_spec.md"), ("Bash", "")]
    open_ = set()
    def w(ev):
        ev["t"] = int(time.time())
        with open(FEED, "a", encoding="utf-8") as f:
            f.write(json.dumps(ev) + "\n")
    w({"event": "SessionStart", "session": "demo"})
    while True:
        a = random.choice(cast)
        if a not in open_ and random.random() < .5:
            open_.add(a); w({"event": "SubagentStart", "agent": a})
        elif a in open_:
            if random.random() < .12:
                open_.discard(a); w({"event": "SubagentStop", "agent": a})
            else:
                tl, fl = random.choice(tools); w({"event": "PreToolUse", "agent": a, "tool": tl, "file": fl})
        if random.random() < .05:
            w({"event": "Notification", "note": "permission_prompt"})
        time.sleep(1.2)

class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass
    def do_GET(self):
        if self.path.startswith("/api/state"):
            body, ctype = json.dumps(build_state()).encode(), "application/json"
        elif self.path in ("/", "/index.html"):
            with open(os.path.join(HERE, "index.html"), "rb") as f:
                body, ctype = f.read(), "text/html; charset=utf-8"
        elif self.path.startswith("/avatars/") and self.path.endswith(".png") and ".." not in self.path:
            f = os.path.join(ROOT, "assets", "ui", "status_board", "avatars", os.path.basename(self.path))
            if not os.path.isfile(f):
                self.send_error(404); return
            with open(f, "rb") as fh:
                body, ctype = fh.read(), "image/png"
        else:
            self.send_error(404); return
        self.send_response(200)
        self.send_header("Content-Type", ctype)
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

if __name__ == "__main__":
    if DEMO:
        threading.Thread(target=demo_loop, daemon=True).start()
    print(f"Overlord status board: http://127.0.0.1:{PORT}  (Ctrl+C to stop)")
    ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()

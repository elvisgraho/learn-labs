#!/usr/bin/env bash
set -euo pipefail

SCORING_PORT="${SCORING_PORT:-8080}"
DB="/var/lib/koth/scores.db"
KING="/root/king.txt"

mkdir -p /var/lib/koth

# ── SQLite schema ─────────────────────────────────────────────────────────────
sqlite3 "$DB" <<'SQL'
CREATE TABLE IF NOT EXISTS scores (
  king       TEXT PRIMARY KEY,
  ticks      INTEGER DEFAULT 0,
  claims     INTEGER DEFAULT 0,
  first_seen TEXT,
  last_seen  TEXT
);
CREATE TABLE IF NOT EXISTS events (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  ts         TEXT    DEFAULT (strftime('%Y-%m-%d %H:%M:%S','now','localtime')),
  king       TEXT,
  prev_king  TEXT
);
SQL
chmod 666 "$DB"

# ── Scorer daemon ─────────────────────────────────────────────────────────────
# Reads king.txt every 15 s, records claims and ticks.
cat > /opt/lab/scorer.sh <<SCRIPT
#!/bin/bash
DB="$DB"
KING_FILE="$KING"
PREV=""
while true; do
  KING=\$(cat "\$KING_FILE" 2>/dev/null | tr -dc '[:alnum:]_-' | head -c 32)
  [[ -z "\$KING" ]] && KING="nobody"
  if [[ "\$KING" != "\$PREV" ]]; then
    sqlite3 "\$DB" "
      INSERT INTO events (king, prev_king) VALUES ('\$KING', '\$PREV');
      INSERT INTO scores (king, claims, ticks, first_seen, last_seen)
        VALUES ('\$KING', 1, 0, strftime('%Y-%m-%d %H:%M:%S','now','localtime'),
                               strftime('%Y-%m-%d %H:%M:%S','now','localtime'))
        ON CONFLICT(king) DO UPDATE SET
          claims   = claims + 1,
          last_seen = strftime('%Y-%m-%d %H:%M:%S','now','localtime');
    " 2>/dev/null
    PREV="\$KING"
  fi
  if [[ "\$KING" != "nobody" ]]; then
    sqlite3 "\$DB" "
      UPDATE scores SET
        ticks     = ticks + 1,
        last_seen = strftime('%Y-%m-%d %H:%M:%S','now','localtime')
      WHERE king = '\$KING';
    " 2>/dev/null
  fi
  sleep 15
done
SCRIPT
chmod +x /opt/lab/scorer.sh

# ── Web dashboard (stdlib only, no pip) ──────────────────────────────────────
cat > /opt/lab/dashboard.py <<PYEOF
#!/usr/bin/env python3
"""KoTH scoring dashboard — no external deps."""
import sqlite3, os
from http.server import HTTPServer, BaseHTTPRequestHandler

DB   = "$DB"
PORT = int(os.environ.get("SCORING_PORT", "$SCORING_PORT"))

CSS = """
* { box-sizing: border-box; margin: 0; padding: 0; }
body { background: #0d1117; color: #c9d1d9; font-family: monospace; padding: 24px; }
h1   { color: #ffd700; font-size: 1.8em; margin-bottom: 4px; }
.sub { color: #6e7681; font-size: 0.85em; margin-bottom: 20px; }
.banner { background: #161b22; border: 2px solid #ffd700; border-radius: 8px;
          padding: 16px 20px; margin-bottom: 24px; }
.banner .label { color: #6e7681; font-size: 0.9em; }
.banner .name  { color: #ffd700; font-size: 2.2em; font-weight: bold; }
.banner .ticks { color: #8b949e; font-size: 0.95em; margin-top: 4px; }
h2 { color: #58a6ff; font-size: 1em; margin-bottom: 8px; }
section { margin-bottom: 28px; }
table { width: 100%; border-collapse: collapse; }
th { background: #161b22; color: #58a6ff; padding: 8px 12px; text-align: left;
     border-bottom: 1px solid #30363d; font-size: 0.9em; }
td { padding: 7px 12px; border-bottom: 1px solid #21262d; font-size: 0.9em; }
tr:hover td { background: #161b22; }
.gold   { color: #ffd700; }
.silver { color: #c0c0c0; }
.bronze { color: #cd7f32; }
.green  { color: #3fb950; }
.red    { color: #f85149; }
.dim    { color: #6e7681; }
"""

def query(sql, params=()):
    c = sqlite3.connect(DB)
    r = c.execute(sql, params).fetchall()
    c.close()
    return r

def td(val, cls=""):
    return f'<td class="{cls}">{val}</td>' if cls else f"<td>{val}</td>"

def render():
    scores = query("SELECT king,ticks,claims,first_seen FROM scores ORDER BY ticks DESC LIMIT 20")
    events = query("SELECT ts,king,prev_king FROM events ORDER BY id DESC LIMIT 30")
    current = scores[0][0] if scores else "nobody"
    cur_ticks = scores[0][1] if scores else 0

    rows_lb = ""
    medals = ["gold", "silver", "bronze"]
    for i, (king, ticks, claims, first) in enumerate(scores):
        cls = medals[i] if i < 3 else ""
        rows_lb += f"<tr><td class='{cls}'>{i+1}</td>{td(king,cls)}{td(ticks)}{td(claims)}{td(first,'dim')}</tr>"

    rows_ev = ""
    for ts, king, prev in events:
        rows_ev += f"<tr>{td(ts,'dim')}<td class='green'>{king}</td><td class='red'>{prev or '—'}</td></tr>"

    secs = cur_ticks * 15
    held = f"{secs//60}m {secs%60}s" if secs >= 60 else f"{secs}s"

    return f"""<!DOCTYPE html>
<html><head><meta charset="utf-8"><title>KoTH Scoreboard</title>
<meta http-equiv="refresh" content="5">
<style>{CSS}</style></head>
<body>
<h1>&#9812; King of the Hill</h1>
<p class="sub">Auto-refresh every 5 s &nbsp;|&nbsp; 1 tick &#8776; 15 s &nbsp;|&nbsp; :{PORT}</p>

<div class="banner">
  <div class="label">Current King</div>
  <div class="name">{current}</div>
  <div class="ticks">Held for {held} ({cur_ticks} ticks this reign)</div>
</div>

<section>
  <h2>Leaderboard</h2>
  <table>
    <tr><th>#</th><th>Name</th><th>Ticks</th><th>Claims</th><th>First Seen</th></tr>
    {rows_lb}
  </table>
</section>

<section>
  <h2>King Changes</h2>
  <table>
    <tr><th>Time</th><th>New King</th><th>Dethroned</th></tr>
    {rows_ev}
  </table>
</section>
</body></html>"""


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *_): pass
    def do_GET(self):
        body = render().encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

if __name__ == "__main__":
    srv = HTTPServer(("0.0.0.0", PORT), Handler)
    print(f"[koth-dashboard] listening on :{PORT}", flush=True)
    srv.serve_forever()
PYEOF
chmod +x /opt/lab/dashboard.py

# ── Systemd units ─────────────────────────────────────────────────────────────
cat > /etc/systemd/system/koth-scorer.service <<EOF
[Unit]
Description=KoTH Scorer Daemon
After=multi-user.target

[Service]
Type=simple
ExecStart=/bin/bash /opt/lab/scorer.sh
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

cat > /etc/systemd/system/koth-dashboard.service <<EOF
[Unit]
Description=KoTH Scoring Dashboard
After=koth-scorer.service

[Service]
Type=simple
Environment="SCORING_PORT=${SCORING_PORT}"
ExecStart=/usr/bin/python3 /opt/lab/dashboard.py
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable koth-scorer.service  koth-dashboard.service
systemctl start  koth-scorer.service  koth-dashboard.service

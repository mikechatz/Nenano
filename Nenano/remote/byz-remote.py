#!/usr/bin/env python3
# Nenano — the remote palette (Nenano 1.0, build 0.1.3.cla).
#
# A phone, tablet or another computer on the same local network (Wi-Fi) becomes a palette for the plugin.
# This small server shows the palette page to the device and hands its taps to the plugin through files in
# the plugin folder. The plugin window in MuseScore must stay open (it may be minimised).
#
#   Start:  double-click start-remote-palette.bat (Windows), start-remote-palette.command (macOS)
#           or run:  python3 byz-remote.py
#   Stop:   the Stop button in the plugin's "Remote palette" tab, or close this window (Ctrl+C).
#
# Needs Python 3.7 or later, nothing else. Local network only: the page and the taps need the code (token) that
# the QR code carries. The files it uses, in the plugin folder:
#   byz-remote.json        written here: the address, the code, the QR code, and "still running" every 2 s
#   byz-remote-in.json     written here: the taps, for the plugin to carry out
#   byz-remote-pal.json    written by the plugin: the palettes, as in its window
#   byz-remote-live.json   written by the plugin: what it says, the taps done, Stop
#   byz-remote-forms.json  written by the plugin: its other tabs (Custom martyriai, Echos, Instruments, Settings, Diagnostics)
# Licence: GPL-3.0, as the plugin.
import json, os, secrets, socket, sys, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
PLUGIN = os.path.dirname(HERE)
F_INFO = os.path.join(PLUGIN, "byz-remote.json")
F_IN = os.path.join(PLUGIN, "byz-remote-in.json")
F_PAL = os.path.join(PLUGIN, "byz-remote-pal.json")
F_LIVE = os.path.join(PLUGIN, "byz-remote-live.json")
F_FORMS = os.path.join(PLUGIN, "byz-remote-forms.json")
PORTS = range(8642, 8662)
KEEP = 60                        # taps kept in byz-remote-in.json
CTL_KINDS = {"button", "check", "radio", "combo", "spin", "pick", "field"}
ACTIONS = {"martyria", "snap", "prev", "next", "delete", "undo", "redo", "notime", "noacc", "nofthora"}


# ------------------------------------------------------------------ QR code (byte mode, level M, versions 1–10)
# After the QR code specification (ISO/IEC 18004); the layout of the steps follows Project Nayuki's generator.
_M = {  # version: (EC codewords per block, [(blocks, data codewords per block), ...])
    1: (10, [(1, 16)]), 2: (16, [(1, 28)]), 3: (26, [(1, 44)]), 4: (18, [(2, 32)]), 5: (24, [(2, 43)]),
    6: (16, [(4, 27)]), 7: (18, [(4, 31)]), 8: (22, [(2, 38), (2, 39)]), 9: (22, [(3, 36), (2, 37)]),
    10: (26, [(4, 43), (1, 44)])}
_ALIGN = {1: [], 2: [6, 18], 3: [6, 22], 4: [6, 26], 5: [6, 30], 6: [6, 34], 7: [6, 22, 38], 8: [6, 24, 42],
          9: [6, 26, 46], 10: [6, 28, 50]}


def _gf_mul(x, y):
    z = 0
    for i in range(7, -1, -1):
        z = (z << 1) ^ ((z >> 7) * 0x11D)
        z ^= ((y >> i) & 1) * x
    return z


def _rs_divisor(degree):
    res = [0] * (degree - 1) + [1]
    root = 1
    for _ in range(degree):
        for j in range(degree):
            res[j] = _gf_mul(res[j], root)
            if j + 1 < degree:
                res[j] ^= res[j + 1]
        root = _gf_mul(root, 0x02)
    return res


def _rs_remainder(data, div):
    res = [0] * len(div)
    for b in data:
        f = b ^ res.pop(0)
        res.append(0)
        for i, c in enumerate(div):
            res[i] ^= _gf_mul(c, f)
    return res


def qr_matrix(text):
    """The QR code of text, as a list of rows of 0 and 1 (1 = dark), without the quiet zone."""
    data = text.encode("utf-8")
    for ver in range(1, 11):
        ec, groups = _M[ver]
        cap = sum(n * k for n, k in groups)
        cbits = 8 if ver < 10 else 16
        if 4 + cbits + 8 * len(data) <= cap * 8:
            break
    else:
        raise ValueError("text too long for the QR code")
    bb = []

    def put(v, n):
        for i in range(n - 1, -1, -1):
            bb.append((v >> i) & 1)
    put(4, 4); put(len(data), cbits)
    for b in data:
        put(b, 8)
    put(0, min(4, cap * 8 - len(bb)))
    put(0, (-len(bb)) % 8)
    pad = 0xEC
    while len(bb) < cap * 8:
        put(pad, 8); pad ^= 0xEC ^ 0x11
    words = [int("".join(map(str, bb[i:i + 8])), 2) for i in range(0, len(bb), 8)]
    div = _rs_divisor(ec)
    blocks, k = [], 0
    for n, dl in groups:
        for _ in range(n):
            d = words[k:k + dl]; k += dl
            blocks.append((d, _rs_remainder(d, div)))
    out = []
    for i in range(max(len(b[0]) for b in blocks)):
        for d, _ in blocks:
            if i < len(d):
                out.append(d[i])
    for i in range(ec):
        for _, e in blocks:
            out.append(e[i])

    size = ver * 4 + 17
    mod = [[0] * size for _ in range(size)]
    fun = [[False] * size for _ in range(size)]

    def setf(x, y, dark):
        mod[y][x] = 1 if dark else 0; fun[y][x] = True
    for i in range(size):
        setf(6, i, i % 2 == 0); setf(i, 6, i % 2 == 0)
    for cx, cy in ((3, 3), (size - 4, 3), (3, size - 4)):
        for dy in range(-4, 5):
            for dx in range(-4, 5):
                x, y = cx + dx, cy + dy
                if 0 <= x < size and 0 <= y < size:
                    setf(x, y, max(abs(dx), abs(dy)) not in (2, 4))
    al = _ALIGN[ver]
    for i, ax in enumerate(al):
        for j, ay in enumerate(al):
            if (i == 0 and j == 0) or (i == 0 and j == len(al) - 1) or (i == len(al) - 1 and j == 0):
                continue
            for dy in range(-2, 3):
                for dx in range(-2, 3):
                    setf(ax + dx, ay + dy, max(abs(dx), abs(dy)) != 1)

    def draw_format(mask):
        v = (0 << 3) | mask                          # level M = 0b00
        r = v
        for _ in range(10):
            r = (r << 1) ^ ((r >> 9) * 0x537)
        b = ((v << 10) | r) ^ 0x5412
        bit = lambda i: (b >> i) & 1
        for i in range(6):
            setf(8, i, bit(i))
        setf(8, 7, bit(6)); setf(8, 8, bit(7)); setf(7, 8, bit(8))
        for i in range(9, 15):
            setf(14 - i, 8, bit(i))
        for i in range(8):
            setf(size - 1 - i, 8, bit(i))
        for i in range(8, 15):
            setf(8, size - 15 + i, bit(i))
        setf(8, size - 8, True)
    draw_format(0)
    if ver >= 7:
        r = ver
        for _ in range(12):
            r = (r << 1) ^ ((r >> 11) * 0x1F25)
        b = (ver << 12) | r
        for i in range(18):
            d = (b >> i) & 1
            a, c = size - 11 + i % 3, i // 3
            setf(a, c, d); setf(c, a, d)
    i, right, nbits = 0, size - 1, len(out) * 8
    while right >= 1:
        if right == 6:
            right = 5
        for vert in range(size):
            for j in range(2):
                x = right - j
                up = ((right + 1) & 2) == 0
                y = size - 1 - vert if up else vert
                if not fun[y][x] and i < nbits:
                    mod[y][x] = (out[i >> 3] >> (7 - (i & 7))) & 1
                    i += 1
        right -= 2

    masks = [lambda x, y: (x + y) % 2 == 0, lambda x, y: y % 2 == 0, lambda x, y: x % 3 == 0,
             lambda x, y: (x + y) % 3 == 0, lambda x, y: (x // 3 + y // 2) % 2 == 0,
             lambda x, y: x * y % 2 + x * y % 3 == 0, lambda x, y: (x * y % 2 + x * y % 3) % 2 == 0,
             lambda x, y: ((x + y) % 2 + x * y % 3) % 2 == 0]

    def apply(m):
        for y in range(size):
            for x in range(size):
                if not fun[y][x] and masks[m](x, y):
                    mod[y][x] ^= 1

    def penalty():
        p = 0
        lines = [row[:] for row in mod] + [[mod[y][x] for y in range(size)] for x in range(size)]
        for ln in lines:
            run = 1
            for k2 in range(1, size + 1):
                if k2 < size and ln[k2] == ln[k2 - 1]:
                    run += 1
                else:
                    if run >= 5:
                        p += 3 + run - 5
                    run = 1
            s = "0000" + "".join(map(str, ln)) + "0000"
            for pat in ("10111010000", "00001011101"):
                st = s.find(pat)
                while st >= 0:
                    p += 40; st = s.find(pat, st + 1)
        for y in range(size - 1):
            for x in range(size - 1):
                c = mod[y][x]
                if c == mod[y][x + 1] == mod[y + 1][x] == mod[y + 1][x + 1]:
                    p += 3
        dark = sum(map(sum, mod)); tot = size * size
        p += (-(-abs(dark * 20 - tot * 10) // tot) - 1) * 10 if dark * 20 != tot * 10 else 0
        return p
    best, bm = None, 0
    for m in range(8):
        apply(m); draw_format(m)
        pe = penalty()
        if best is None or pe < best:
            best, bm = pe, m
        apply(m)
    apply(bm); draw_format(bm)
    return mod


def qr_console(rows):
    """For a dark console: light modules drawn, dark ones left blank (a quiet zone of 2 around)."""
    n = len(rows) + 4
    full = [[0] * n for _ in range(2)] + [[0, 0] + r + [0, 0] for r in rows] + [[0] * n for _ in range(2)]
    return "\n".join("".join("  " if c else "██" for c in r) for r in full)


# ------------------------------------------------------------------ files
def write_json(path, obj):
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(obj, f, ensure_ascii=False)
    for _ in range(10):                          # the plugin may be reading it (Windows): try again a little later
        try:
            os.replace(tmp, path); return
        except OSError:
            time.sleep(0.05)


def read_json(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def lan_address():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("10.255.255.255", 1))           # nothing is sent: it only picks the network interface
        ip = s.getsockname()[0]
    except OSError:
        ip = ""
    finally:
        s.close()
    if not ip or ip.startswith("127."):
        try:
            ips = [a for a in socket.gethostbyname_ex(socket.gethostname())[2] if not a.startswith("127.")]
            ip = ips[0] if ips else "127.0.0.1"
        except OSError:
            ip = "127.0.0.1"
    return ip


class State:
    lock = threading.Lock()
    token = ""
    session = ""
    seq = 0
    cmds = []
    clients = {}                                   # address: last time seen
    taps = 0
    stop = False


def add_cmds(cmds):
    now = int(time.time() * 1000)
    with State.lock:
        for c in cmds:
            State.seq += 1
            c["seq"] = State.seq; c["at"] = now
            State.cmds.append(c)
        State.cmds = State.cmds[-KEEP:]
        State.taps += len(cmds)
        write_json(F_IN, {"format": "byz-remote-in/1", "session": State.session, "cmds": State.cmds})
        return State.seq


def clean(c):
    """A tap from the page, checked: only palette taps and the plugin's own buttons."""
    if not isinstance(c, dict):
        return None
    a = c.get("a")
    if a == "pal":
        sec, i = c.get("sec"), c.get("id")
        if isinstance(sec, str) and isinstance(i, str) and 0 < len(sec) <= 40 and 0 < len(i) <= 80:
            return {"a": "pal", "sec": sec, "id": i}
    elif a == "act" and c.get("what") in ACTIONS:
        return {"a": "act", "what": c["what"]}
    elif a == "ctl":
        tab, path, kind, v = c.get("tab"), c.get("p"), c.get("kind"), c.get("v", 0)
        if isinstance(tab, int) and tab in (3, 4, 5, 7, 8) and isinstance(path, str) and 0 < len(path) <= 80 \
                and all(ch.isdigit() or ch == "." for ch in path) and kind in CTL_KINDS \
                and (isinstance(v, (int, float)) or (isinstance(v, str) and len(v) <= 200)):
            return {"a": "ctl", "tab": tab, "p": path, "kind": kind, "v": v}
    elif a in ("tempo", "tempoPick"):
        u = c.get("unit")
        if isinstance(u, (int, float)) and 0 < u <= 64:
            return {"a": a, "unit": u}
    elif a == "tempoShow":
        return {"a": "tempoShow", "on": bool(c.get("on"))}
    elif a == "echos":
        i = c.get("id")
        if isinstance(i, int) and 0 <= i < 10000:
            return {"a": "echos", "id": i, "opt": bool(c.get("opt"))}
    elif a == "beat":
        n = str(c.get("n", ""))
        if n.isdigit() and 0 < len(n) <= 3:
            return {"a": "beat", "n": n}
    return None


MIME = {".html": "text/html; charset=utf-8", ".otf": "font/otf", ".png": "image/png", ".json": "application/json",
        ".webmanifest": "application/manifest+json"}


class Handler(BaseHTTPRequestHandler):
    server_version = "NenanoRemote/1"

    def log_message(self, *a):
        pass

    def send(self, code, body, ctype="application/json", cache=False):
        if isinstance(body, str):
            body = body.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "max-age=3600" if cache else "no-store")
        self.end_headers()
        self.wfile.write(body)

    def token_ok(self, given):
        return isinstance(given, str) and secrets.compare_digest(given, State.token)

    def query(self):
        q = {}
        if "?" in self.path:
            for part in self.path.split("?", 1)[1].split("&"):
                if "=" in part:
                    k, v = part.split("=", 1); q[k] = v
        return q

    def seen(self):
        with State.lock:
            State.clients[self.client_address[0]] = time.time()

    def do_GET(self):
        path = self.path.split("?", 1)[0]
        if path in ("/", "/index.html"):
            return self.file(os.path.join(HERE, "palette.html"))
        if path == "/NeanesBN.otf":
            return self.file(os.path.join(PLUGIN, "NeanesBN.otf"), cache=True)
        if path in ("/icon-192.png", "/icon-512.png", "/apple-touch-icon.png"):
            return self.file(os.path.join(HERE, path[1:]), cache=True)
        if path == "/manifest.webmanifest":
            t = self.query().get("t", "")
            if not self.token_ok(t):
                t = ""
            m = {"name": "Nenano palette", "short_name": "Nenano", "display": "standalone",
                 "start_url": "/?t=" + t, "background_color": "#1e1e22", "theme_color": "#1e1e22",
                 "icons": [{"src": "/icon-192.png", "sizes": "192x192", "type": "image/png"},
                           {"src": "/icon-512.png", "sizes": "512x512", "type": "image/png"}]}
            return self.send(200, json.dumps(m), MIME[".webmanifest"])
        if path in ("/pal", "/live", "/forms"):
            if not self.token_ok(self.query().get("t")):
                return self.send(403, '{"error":"token"}')
            self.seen()
            if path in ("/pal", "/forms"):
                try:
                    with open(F_PAL if path == "/pal" else F_FORMS, "rb") as f:
                        return self.send(200, f.read())
                except OSError:
                    return self.send(404, '{"error":"not written yet"}')
            live = read_json(F_LIVE) or {}
            live["now"] = int(time.time() * 1000)
            live["session"] = State.session
            return self.send(200, json.dumps(live, ensure_ascii=False))
        self.send(404, '{"error":"not found"}')

    def do_POST(self):
        if self.path.split("?", 1)[0] != "/cmd":
            return self.send(404, '{"error":"not found"}')
        try:
            n = int(self.headers.get("Content-Length", "0"))
            body = json.loads(self.rfile.read(min(n, 20000)).decode("utf-8"))
        except (ValueError, UnicodeDecodeError):
            return self.send(400, '{"error":"bad request"}')
        if not self.token_ok(body.get("t")):
            return self.send(403, '{"error":"token"}')
        self.seen()
        cmds = [c for c in (clean(x) for x in (body.get("cmds") or [])[:20]) if c]
        if not cmds:
            return self.send(400, '{"error":"nothing to do"}')
        seq = add_cmds(cmds)
        self.send(200, json.dumps({"ok": True, "seq": seq}))

    def file(self, p, cache=False):
        try:
            with open(p, "rb") as f:
                data = f.read()
        except OSError:
            return self.send(404, '{"error":"missing file"}')
        self.send(200, data, MIME.get(os.path.splitext(p)[1], "application/octet-stream"), cache)


def main():
    if not os.path.isfile(os.path.join(PLUGIN, "ByzantineNotation.qml")):
        print("This file must stay in the folder 'remote' inside the plugin folder ByzantineNotation.")
        return 2
    old = read_json(F_INFO) or {}
    State.token = old.get("token") if isinstance(old.get("token"), str) and len(old.get("token")) >= 16 else secrets.token_urlsafe(12)
    State.session = secrets.token_hex(4)
    srv = None
    for port in PORTS:
        try:
            srv = ThreadingHTTPServer(("0.0.0.0", port), Handler); break
        except OSError:
            continue
    if not srv:
        print("No free port between %d and %d." % (PORTS[0], PORTS[-1])); return 1
    srv.daemon_threads = True
    ip = lan_address()
    url = "http://%s:%d/?t=%s" % (ip, port, State.token)
    qr = qr_matrix(url)
    write_json(F_IN, {"format": "byz-remote-in/1", "session": State.session, "cmds": []})
    started = int(time.time() * 1000)

    def info(running=True):
        now = time.time()
        with State.lock:
            devices = sum(1 for t in State.clients.values() if now - t < 10)
            taps = State.taps
        write_json(F_INFO, {"format": "byz-remote/1", "running": running, "url": url, "address": "%s:%d" % (ip, port),
                            "token": State.token, "session": State.session, "started": started,
                            "alive": int(now * 1000), "devices": devices, "taps": taps,
                            "qr": ["".join(map(str, r)) for r in qr]})

    def beat():
        while not State.stop:
            info()
            live = read_json(F_LIVE) or {}
            if live.get("stop") and live.get("stopAt", 0) > started:
                print("\nStopped from the plugin.")
                State.stop = True
                srv.shutdown()
                return
            time.sleep(2)
    info()
    print("Nenano — remote palette")
    print("On a phone, tablet or computer on the same Wi-Fi, scan the QR code (also in the plugin's")
    print("Remote palette tab) or open:\n\n    " + url + "\n")
    print(qr_console(qr))
    print("\nKeep the plugin window open in MuseScore (it may be minimised).")
    print("To stop: the Stop button in the plugin, or close this window.")
    threading.Thread(target=beat, daemon=True).start()
    try:
        srv.serve_forever(poll_interval=0.3)
    except KeyboardInterrupt:
        pass
    finally:
        State.stop = True
        info(False)
    return 0


if __name__ == "__main__":
    sys.exit(main())

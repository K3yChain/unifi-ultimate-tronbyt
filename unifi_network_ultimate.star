"""
Applet: UniFi Ultimate
Summary: Animated UniFi network dashboard
Description: Rotates through online clients, top clients by traffic, live download and upload gauges, download and upload over the last hour, a replay of the last speed test, weakest Wi-Fi clients, WAN status, network devices, network topology with a dot for each client, and pending updates. Optional UniFi Protect camera screen. Choose Professional, Playful or Extra theme. Talks to your console's local Network integration API with a Network API key, and uses additional console APIs for extras, falling back gracefully when they are unavailable.
Author: Nick Raccioppi
"""

load("cache.star", "cache")
load("encoding/json.star", "json")
load("hash.star", "hash")
load("http.star", "http")
load("math.star", "math")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

PINK = "#FF3EC8"
HOTPINK = "#FF3EC8"
CYAN = "#00F0FF"
LIME = "#8CFF3E"
YELLOW = "#FFE93E"
PURPLE = "#C58CFF"
ORANGE = "#FF9A2E"
WHITE = "#FFFFFF"
DIM = "#D0D0D0"
RED = "#FF4D5E"
BLUE = "#4DA6FF"
LABEL = "#D0D0D0"
ACCENT = "#00F0FF"

LOCAL_PATH = "/proxy/network/integration/v1"
CLASSIC_PATH = "/proxy/network/api/s/"
PROTECT_PATH = "/proxy/protect/integration/v1"

TTL_SITES = 3600
TTL_LIVE = 30
TTL_SNAP = 60

SCREENS = [
    ("clients", "Clients"),
    ("top", "Top clients"),
    ("speed", "Live traffic gauges"),
    ("history", "Traffic history (last hour)"),
    ("wan", "WAN status"),
    ("devices", "Network devices"),
    ("ap", "Top clients: 24h + live"),
    ("updates", "Pending updates"),
    ("camera", "Camera (Protect)"),
]

# Each screen holds for 25 frames, followed by a 4-frame transition.
# Fast, Normal and Chill hold for 3, 5 and 8 seconds respectively.
SPEEDS = {"chill": 320, "normal": 200, "fast": 120}
HOLD_FRAMES = 25

GATEWAY_MODELS = ("gateway", "dream", "udm", "udr", "udw", "ucg", "uxg", "usg", "ugw")

HOST_CHARS = (
    "abcdefghijklmnopqrstuvwxyz" +
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ" +
    "0123456789.-_:[]"
)

# ---------------------------------------------------------------- themes

# All theme-dependent colors, labels and effects live here.
THEMES = {
    "professional": {
        "colors": {
            "topo_line": "#606060",
            "topo_wired": "#2D9CFF",
            "CYAN": "#2D9CFF",
            "PINK": "#FF9F1C",
            "HOTPINK": "#FF9F1C",
            "LIME": "#45C98A",
            "YELLOW": "#FFD23F",
            "PURPLE": "#A58AF0",
            "ORANGE": "#FF9F1C",
            "WHITE": "#FFFFFF",
            "DIM": "#D0D0D0",
            "RED": "#FF5A52",
            "BLUE": "#2D9CFF",
            "LABEL": "#B8B8B8",
            "ACCENT": "#2D9CFF",
            "down": "#2DD4BF",
            "down_edge": "#91F0E2",
            "down_fill": "#174E4A",
            "up": "#A78BFA",
            "up_edge": "#D0C2FD",
            "up_fill": "#40336B",
            "gray": "#B0B0B0",
            "traffic_track": "#1F3B44",
            "traffic_track_up": "#302B4A",
            "traffic_grid": "#294652",
            "traffic_label": "#A8B0B5",
            "traffic_peak": "#E0E6E8",
            "base": "#707070",
        },
        "labels": {
            "st_ping_title": "Ping",
            "st_down": "Download",
            "st_up": "Upload",
            "st_down_comment": "Download",
            "st_up_comment": "Upload",
            "st_done": "",
            "st_ran": "ran ",
            "st_ago": " ago",
            "st_now": "ran just now",
            "st_unknown_time": "Mbps",
            "cam_person": "Person",
            "cam_vehicle": "Vehicle",
            "cam_animal": "Animal",
            "cam_package": "Package",
            "cam_motion": "Motion",
            "cam_last_seen": "Last seen",
            "cam_ago_old": " ago",
            "cam_events_unavailable": "Live snapshot",
            "cam_no_events": "No detections",
            "topo_wan": "WAN",
            "topo_device": "Device",
            "topo_none": "No clients",
            "topo_other": "Other",
            "clients": "Clients",
            "clients_count": "ONLINE",
            "wifi": "WIFI ",
            "wired": "  LAN ",
            "unknown": "Unknown",
            "no_clients": "No clients",
            "top": "Top Clients",
            "recent": "New Clients",
            "wan_ok": "WAN",
            "wan_down": "WAN Down",
            "wan_none": "No WAN data",
            "wan_check": "Check modem",
            "wan_extra": "",
            "devices": "Devices",
            "dev_ok": "ONLINE",
            "dev_bad": "OFFLINE",
            "traffic": "Top Traffic",
            "no_stats": "No stats",
            "no_traffic": "No clients",
            "updates": "Updates",
            "updates_pending": "Updates",
            "no_update": "No update info",
            "update_detail": "Check console",
            "updated1": "All devices",
            "updated2": "up to date",
            "camera": "Camera",
            "cam_error": "Unavailable",
            "cam_perm": "No permission",
            "cam_none": "No camera",
            "cam_snap": "No snapshot",
            "cam_cap1": "Camera",
            "cam_cap2": "Camera",
            "cam_cap3": "Camera",
            "weak": "Weakest Clients",
            "weak_good": "Wi-Fi looks good",
            "no_data1": "No traffic data",
            "no_data2": "Check back soon",
            "peak": "Peak",
            "history_title": "History",
            "host_title": "Set console",
            "host_detail": "Enter hostname",
            "bad_host": "Invalid address",
            "check_address": "Check address",
            "use_host": "Use hostname",
            "use_host_detail": "Trusted HTTPS name",
            "bad_key": "Invalid API key",
            "check_key": "Check API key",
            "denied": "Access denied",
            "check_scope": "Check permissions",
            "not_console": "Invalid response",
            "no_sites": "No sites found",
            "device_error": "Cannot load devices",
            "no_key": "API key required",
            "enter_key": "Enter your API key",
            "invalid_key_detail": "Check API key",
            "http_suffix": "",
        },
        "sparks": ["#FF9F1C", "#2D9CFF", "#45C98A", "#FFD23F"],
        "sparkles": "none",
        "confetti": False,
        "transitions": "slide",
        "chart_effect": "smooth",
        "speedtest_motion": "smooth",
        "animated_devices": False,
    },
    "playful": {
        "colors": {
            "topo_line": "#808080",
            "topo_wired": "#35B5FF",
            "CYAN": "#35B5FF",
            "PINK": "#FFAB35",
            "HOTPINK": "#FFAB35",
            "LIME": "#55E58B",
            "YELLOW": "#FFE066",
            "PURPLE": "#B99BFF",
            "ORANGE": "#FFAB35",
            "WHITE": "#FFFFFF",
            "DIM": "#E0E0E0",
            "RED": "#FF6660",
            "BLUE": "#35B5FF",
            "LABEL": "#D0D0D0",
            "ACCENT": "#35B5FF",
            "down": "#35B5FF",
            "down_edge": "#A8DCFF",
            "down_fill": "#1268B0",
            "up": "#FFAB35",
            "up_edge": "#FFDCAA",
            "up_fill": "#B86200",
            "gray": "#B8B8B8",
            "traffic_track": "#203C50",
            "traffic_track_up": "#49341F",
            "traffic_grid": "#293D48",
            "traffic_label": "#B8B8B8",
            "traffic_peak": "#FFE066",
            "base": "#808080",
        },
        "labels": {
            "st_ping_title": "Ping",
            "st_down": "Download",
            "st_up": "Upload",
            "st_down_comment": "Here we go!",
            "st_up_comment": "Keep going!",
            "st_done": "All done!",
            "st_ran": "ran ",
            "st_ago": " ago",
            "st_now": "ran just now",
            "st_unknown_time": "Mbps",
            "cam_person": "Person",
            "cam_vehicle": "Vehicle",
            "cam_animal": "Animal",
            "cam_package": "Package",
            "cam_motion": "Motion",
            "cam_last_seen": "Last seen",
            "cam_ago_old": " ago",
            "cam_events_unavailable": "Live snapshot",
            "cam_no_events": "All quiet",
            "topo_wan": "WAN",
            "topo_device": "Device",
            "topo_none": "No clients",
            "topo_other": "Other",
            "clients": "Clients",
            "clients_count": "ONLINE",
            "wifi": "WIFI ",
            "wired": "  WIRED ",
            "unknown": "Unknown",
            "no_clients": "No clients yet",
            "top": "Busy Clients",
            "recent": "New Arrivals",
            "wan_ok": "Internet",
            "wan_down": "Internet Down",
            "wan_none": "No info yet",
            "wan_check": "Check your modem",
            "wan_extra": "Try a restart?",
            "devices": "Devices",
            "dev_ok": "ALL GOOD",
            "dev_bad": "CHECK",
            "traffic": "Busy Traffic",
            "no_stats": "No stats",
            "no_traffic": "No clients yet",
            "updates": "Updates",
            "updates_pending": "New Updates",
            "no_update": "No update info",
            "update_detail": "Try again later",
            "updated1": "All good!",
            "updated2": "Up to date",
            "camera": "Camera",
            "cam_error": "Camera offline",
            "cam_perm": "Check access",
            "cam_none": "No camera found",
            "cam_snap": "No image yet",
            "cam_cap1": "Camera",
            "cam_cap2": "Peek inside",
            "cam_cap3": "Hello!",
            "weak": "Needs Love",
            "weak_good": "Wi-Fi is happy!",
            "no_data1": "No data yet",
            "no_data2": "Collecting data",
            "peak": "Peak",
            "history_title": "History",
            "host_title": "Add console",
            "host_detail": "Add a hostname",
            "bad_host": "Check address",
            "check_address": "Check address",
            "use_host": "Use hostname",
            "use_host_detail": "Use trusted name",
            "bad_key": "Key not accepted",
            "check_key": "Check your key",
            "denied": "No access",
            "check_scope": "Check permissions",
            "not_console": "Check console",
            "no_sites": "No sites yet",
            "device_error": "Devices missing",
            "no_key": "Add an API key",
            "enter_key": "Add key in settings",
            "invalid_key_detail": "Check your key",
            "http_suffix": "",
        },
        "sparks": ["#FFAB35", "#35B5FF", "#55E58B", "#FFE066"],
        "sparkles": "light",
        "confetti": False,
        "transitions": "mixed",
        "chart_effect": "sparkle",
        "speedtest_motion": "bounce",
        "animated_devices": True,
    },
    "extra": {
        "colors": {
            "topo_line": "#A0A0A0",
            "topo_wired": "#C58CFF",
            "CYAN": "#00F0FF",
            "PINK": "#FF3EC8",
            "HOTPINK": "#FF3EC8",
            "LIME": "#8CFF3E",
            "YELLOW": "#FFE93E",
            "PURPLE": "#C58CFF",
            "ORANGE": "#FF9A2E",
            "WHITE": "#FFFFFF",
            "DIM": "#D0D0D0",
            "RED": "#FF4D5E",
            "BLUE": "#4DA6FF",
            "LABEL": "#D0D0D0",
            "ACCENT": "#00F0FF",
            "down": "#00F0FF",
            "down_edge": "#B8FFFF",
            "down_fill": "#00A8C8",
            "up": "#FF3EC8",
            "up_edge": "#FFB0EB",
            "up_fill": "#D91CA8",
            "gray": "#A0A0A0",
            "traffic_track": "#303D36",
            "traffic_track_up": "#45332F",
            "traffic_grid": "#263C32",
            "traffic_label": "#C8C8C8",
            "traffic_peak": "#FFE066",
            "base": "#808080",
        },
        "labels": {
            "st_ping_title": "PING ME",
            "st_down": "DOWNLOAD",
            "st_up": "UPLOAD",
            "st_down_comment": "zoom zoom",
            "st_up_comment": "slay queen",
            "st_done": "ICONIC!",
            "st_ran": "RAN ",
            "st_ago": " AGO",
            "st_now": "JUST RAN",
            "st_unknown_time": "THAT WAS FAST",
            "cam_person": "PERSON!",
            "cam_vehicle": "CAR!",
            "cam_animal": "CRITTER!",
            "cam_package": "DELIVERY!",
            "cam_motion": "SPICY MOTION!",
            "cam_last_seen": "LAST SEEN",
            "cam_ago_old": "",
            "cam_events_unavailable": "NO TEA YET",
            "cam_no_events": "QUIET, BESTIE",
            "topo_wan": "WAN",
            "topo_device": "Device",
            "topo_none": "LONELY ROUTER",
            "topo_other": "LOST SOULS",
            "clients": "ONLINE RN",
            "clients_count": "BESTIES",
            "wifi": "WIFI ",
            "wired": "  CABLE ",
            "unknown": "Mystery",
            "no_clients": "NOBODY HERE?",
            "top": "MAIN CHARS",
            "recent": "FRESH FACES",
            "wan_ok": "WAN: SERVING",
            "wan_down": "UGH, WAN DOWN",
            "wan_none": "NO WAN DEETS",
            "wan_check": "CHECK THE MODEM",
            "wan_extra": "BESTIE",
            "devices": "THE GEAR",
            "dev_ok": "SLAYING",
            "dev_bad": "NOT OK RN",
            "traffic": "WHO'S POPULAR",
            "no_stats": "No stats",
            "no_traffic": "Nobody here?",
            "updates": "UPDATES",
            "updates_pending": "UPDATE DRAMA",
            "no_update": "No update info",
            "update_detail": "Console is shy",
            "updated1": "All up to date,",
            "updated2": "queen.",
            "camera": "CAM DRAMA",
            "cam_error": "PROTECT SAID NO",
            "cam_perm": "KEY LACKS PROTECT",
            "cam_none": "NO CAM FOUND",
            "cam_snap": "NO SNAPSHOT",
            "cam_cap1": "WHO'S THAT?",
            "cam_cap2": "HI BESTIE",
            "cam_cap3": "SMIZE!",
            "weak": "Laggy Besties",
            "weak_good": "WIFI IS SLAYING",
            "no_data1": "GATHERING",
            "no_data2": "HOUR DATA",
            "peak": "PK",
            "history_title": "HISTORY",
            "host_title": "ADD A HOST",
            "host_detail": "CONSOLE NAME PLZ",
            "bad_host": "BAD ADDRESS",
            "check_address": "CHECK 4 TYPOS",
            "use_host": "IP? NO THX",
            "use_host_detail": "USE TRUSTED NAME",
            "bad_key": "BAD KEY, BESTIE",
            "check_key": "CHECK CONSOLE KEY",
            "denied": "KEY SAYS NO",
            "check_scope": "CHECK KEY SCOPE",
            "not_console": "NOT A CONSOLE",
            "no_sites": "NO SITES?",
            "device_error": "DEVICE LIST SAD",
            "no_key": "NO KEY? RUDE",
            "enter_key": "PASTE UR API KEY",
            "invalid_key_detail": "CHECK 4 TYPOS",
            "http_suffix": ", UGH",
        },
        "sparks": ["#FF3EC8", "#00F0FF", "#8CFF3E", "#FFE93E"],
        "sparkles": "full",
        "confetti": True,
        "transitions": "mixed",
        "chart_effect": "bounce",
        "speedtest_motion": "bounce",
        "animated_devices": True,
    },
}

def get_theme(config):
    return THEMES.get(config.str("theme") or "professional", THEMES["professional"])

def data_theme(data):
    return data.get("theme", THEMES["professional"])

# ---------------------------------------------------------------- helpers

def dget(d, key, default = None):
    if type(d) != "dict":
        return default
    v = d.get(key, default)
    if v == None:
        return default
    return v

def as_num(v):
    t = type(v)
    if t == "int" or t == "float":
        return v
    return None

def as_list(v):
    if type(v) == "list":
        return v
    return []

def as_text(v):
    if type(v) == "string":
        return v
    return ""

def clean_host(raw):
    """Returns (scheme, host, error). error: None, "empty", "bad", "ip", "mdns"."""
    h = raw.strip()
    if h == "":
        return ("https://", "", "empty")
    scheme = "https://"
    lower = h.lower()
    if lower.startswith("http://"):
        scheme = "http://"
        h = h[7:]
    elif lower.startswith("https://"):
        h = h[8:]
    h = h.split("/")[0].strip()
    if h == "":
        return (scheme, "", "empty")
    for ch in h.codepoints():
        if ch not in HOST_CHARS:
            return (scheme, h, "bad")
    colon = h.rfind(":")
    if colon >= 0 and not h.endswith("]"):
        port = h[colon + 1:]
        if port == "" or not port.isdigit():
            return (scheme, h, "bad")
        if len(port) > 5 or int(port) > 65535:
            return (scheme, h, "bad")
    bare = h.split(":")[0]
    parts = bare.split(".")
    if len(parts) == 4:
        numeric = True
        for p in parts:
            if not p.isdigit():
                numeric = False
        if numeric:
            return (scheme, h, "ip")
    if bare.lower().endswith(".local"):
        return (scheme, h, "mdns")
    return (scheme, h, None)

def key_ok(key):
    for c in key.codepoints():
        if c < " " or c > "~":
            return False
    return True

def api_get(url, key, ttl, params = {}):
    return http.get(
        url,
        headers = {"X-API-KEY": key, "Accept": "application/json"},
        params = params,
        ttl_seconds = ttl,
    )

def resp_json(resp):
    return json.decode(resp.body(), None)

def fmt_scaled(v, div, suffix):
    whole = int(v // div)
    if whole < 10:
        return "%d.%d%s" % (whole, int((v % div) * 10 // div), suffix)
    return "%d%s" % (whole, suffix)

def fmt_rate(bps):
    """Bits per second, at most 5 glyphs."""
    if bps == None:
        return "--"
    if bps < 1000:
        return "%db" % int(bps)
    if bps < 1000000:
        return fmt_scaled(bps, 1000, "K")
    if bps < 1000000000:
        return fmt_scaled(bps, 1000000, "M")
    return fmt_scaled(bps, 1000000000, "G")

def fmt_uptime(sec):
    if sec == None:
        return ""
    sec = int(sec)
    d = sec // 86400
    h = (sec % 86400) // 3600
    m = (sec % 3600) // 60
    if d > 0:
        return "%dD %dH" % (d, h)
    if h > 0:
        return "%dH %dM" % (h, m)
    return "%dM" % m

def pretty_name(name):
    """Tidies client names: drops MAC-ish suffixes and separators."""
    name = name.strip()
    for junk in [" Technologies Inc.", " Technologies", " Inc.", " Corporation", " Co., Ltd.", " Ltd."]:
        if name.endswith(junk):
            name = name[:len(name) - len(junk)]
    parts = name.replace("_", " ").replace("-", " ").split(" ")
    kept = []
    for p in parts:
        hexish = len(p) >= 4 and all([c in "0123456789abcdefABCDEF:" for c in p.codepoints()])
        if hexish and len(kept) > 0:
            continue
        if p != "":
            kept.append(p)
    if len(kept) == 0:
        return name
    return " ".join(kept)

def shorten(name, n):
    name = pretty_name(name)
    if len(name) <= n:
        return name
    return name[:n - 1].rstrip() + "."

def upper(s):
    return s.upper()

# ---------------------------------------------------------------- drawing

def px(color):
    return render.Box(width = 1, height = 1, color = color)

def sparkle(color):
    """A small, vivid sparkle drawn behind the content."""
    return render.Column(children = [
        render.Row(children = [render.Box(width = 1, height = 1), px(color), render.Box(width = 1, height = 1)]),
        render.Row(children = [px(color), px(color), px(color)]),
        render.Row(children = [render.Box(width = 1, height = 1), px(color), render.Box(width = 1, height = 1)]),
    ])

# Keep decorations beside the heading, away from text.
SPARK_SPOTS = [(0, 1), (61, 1)]
SPARK_COLORS = [PINK, CYAN, LIME, YELLOW]

def sparkles(frame, density = 3, colors = SPARK_COLORS):
    """A few colorful sparkles beside the heading."""
    kids = []
    if density > 0:
        for i in range(2):
            x, y = SPARK_SPOTS[i]
            color = colors[(i + frame // 8) % len(colors)]
            if (frame // 4 + i) % 4 == 3:
                child = render.Padding(pad = (1, 1, 0, 0), child = px(color))
            else:
                child = sparkle(color)
            kids.append(render.Padding(pad = (x, y, 0, 0), child = child))
    if len(kids) == 0:
        kids.append(render.Box(width = 1, height = 1))
    return render.Stack(children = kids)

def confetti(frame, n = 14, colors = SPARK_COLORS):
    kids = []
    for i in range(min(n, 4)):
        x = [0, 63, 0, 63][i]
        y = ((frame * (1 + i % 3) * 2) + i * 7) % 36 - 3
        if y < 0:
            continue
        kids.append(render.Padding(pad = (x, y, 0, 0), child = px(colors[i % len(colors)])))
    if len(kids) == 0:
        kids.append(render.Box(width = 1, height = 1))
    return render.Stack(children = kids)

def txt(s, color, font = "tom-thumb"):
    return render.Text(content = s, color = color, font = font)

def title_bar(label, color):
    """Vivid heading with high-contrast text on black."""
    return render.Box(
        width = 64,
        height = 6,
        child = render.Row(
            expanded = True,
            main_align = "center",
            cross_align = "center",
            children = [txt(label, color)],
        ),
    )

def screen(title, title_color, body, frame, spark = 2, spark_color = None, th = None):
    # Draw decorations behind the content so they never cover text.
    if th == None:
        th = THEMES["professional"]
    decor = title_color if title_color != WHITE else th["colors"]["CYAN"]
    colors = [decor, spark_color if spark_color != None else decor]

    # Long headings need the whole title bar.
    density = spark if width_px(title) <= 51 else 0
    if th["sparkles"] == "full":
        density = spark if len([c for c in title.codepoints()]) <= 13 and width_px(title) <= 51 else 0
    elif th["sparkles"] == "none":
        density = 0
    return render.Stack(children = [
        render.Box(width = 64, height = 32, color = "#000000"),
        render.Stack(children = [place(62 if frame // 12 % 2 else 1, 2, px(decor))]) if th["sparkles"] == "light" and density > 0 else sparkles(frame, density, colors),
        render.Column(children = [
            title_bar(title, title_color),
            render.Box(width = 64, height = 26, child = body),
        ]),
    ])

# ---------------------------------------------------------------- cards

def card(title, title_color, detail, th = None):
    if th == None:
        th = THEMES["professional"]
    kids = [
        txt("UNIFI", th["colors"]["CYAN"] if th["sparkles"] != "full" else th["colors"]["PINK"]),
        render.Box(height = 2),
        render.WrappedText(content = title, font = "tom-thumb", color = title_color, width = 62, align = "center"),
    ]
    if detail != "":
        kids.append(render.Box(height = 2))
        kids.append(render.WrappedText(content = detail, font = "tom-thumb", color = DIM, width = 62, align = "center"))
    frames = []
    for f in range(12):
        frames.append(render.Stack(children = [
            render.Box(width = 64, height = 32, color = "#000000"),
            sparkles(f, 0 if th["sparkles"] == "none" else 2, [th["colors"]["CYAN"] if th["sparkles"] != "full" else th["colors"]["PINK"]]),
            render.Box(width = 64, height = 32, child = render.Column(expanded = True, main_align = "center", cross_align = "center", children = kids)),
        ]))
    return render.Root(delay = 250, child = render.Animation(children = frames))

# ---------------------------------------------------------------- data

def client_total(base, site_id, key, filter = None):
    params = {"limit": "1"}
    if filter != None:
        params["filter"] = filter
    resp = api_get(base + "/sites/" + site_id + "/clients", key, TTL_LIVE, params)
    if resp.status_code != 200:
        return None
    return as_num(dget(resp_json(resp), "totalCount"))

def is_gateway(d):
    model = as_text(dget(d, "model", "")).lower()
    for g in GATEWAY_MODELS:
        if g in model:
            return True
    return False

def fetch_all(config, key):
    """Returns (data, error_card)."""
    th = get_theme(config)
    L = th["labels"]
    YELLOW = th["colors"]["YELLOW"]
    ORANGE = th["colors"]["ORANGE"]
    RED = th["colors"]["RED"]
    scheme, host, err = clean_host(config.str("host") or "")
    if err == "empty":
        return (None, card(L["host_title"], YELLOW, L["host_detail"], th = th))
    if err == "bad":
        return (None, card(L["bad_host"], ORANGE, L["check_address"], th = th))
    if err != None and scheme == "https://":
        return (None, card(L["use_host"], ORANGE, L["use_host_detail"], th = th))

    origin = scheme + host
    base = origin + LOCAL_PATH

    sites = api_get(base + "/sites", key, TTL_SITES, {"limit": "1"})
    if sites.status_code == 401:
        return (None, card(L["bad_key"], RED, L["check_key"], th = th))
    if sites.status_code == 403:
        return (None, card(L["denied"], RED, L["check_scope"], th = th))
    if sites.status_code != 200:
        return (None, card(("HTTP %d" + L["http_suffix"]) % sites.status_code, ORANGE, L["check_address"], th = th))
    body = resp_json(sites)
    if body == None:
        return (None, card(L["not_console"], ORANGE, L["check_address"], th = th))
    site_list = as_list(dget(body, "data", []))
    site_id = ""
    if len(site_list) > 0:
        site_id = as_text(dget(site_list[0], "id", ""))
    if site_id == "":
        return (None, card(L["no_sites"], ORANGE, L["check_scope"], th = th))

    dresp = api_get(base + "/sites/" + site_id + "/devices", key, TTL_LIVE, {"limit": "200"})
    if dresp.status_code != 200:
        return (None, card(("HTTP %d" + L["http_suffix"]) % dresp.status_code, ORANGE, L["device_error"], th = th))
    dbody = resp_json(dresp)
    if dbody == None:
        return (None, card(L["not_console"], ORANGE, L["check_address"], th = th))
    devices = [d for d in as_list(dget(dbody, "data", [])) if type(d) == "dict"]

    cresp = api_get(base + "/sites/" + site_id + "/clients", key, TTL_LIVE, {"limit": "200"})
    clients = []
    if cresp.status_code == 200:
        clients = [c for c in as_list(dget(resp_json(cresp), "data", [])) if type(c) == "dict"]

    total = len(clients)
    wireless = len([c for c in clients if dget(c, "type") == "WIRELESS"])
    wired = len([c for c in clients if dget(c, "type") == "WIRED"])
    tc = as_num(dget(resp_json(cresp), "totalCount")) if cresp.status_code == 200 else None
    if tc != None and tc > total:
        # More clients than one page: fall back to filtered counts.
        total = int(tc)
        w = client_total(base, site_id, key, "type.eq('WIRELESS')")
        if w != None:
            wireless = int(w)
            wired = total - wireless

    gateway = None
    for d in devices:
        if is_gateway(d):
            gateway = d
            break
    if gateway == None and len(devices) > 0:
        gateway = devices[0]

    down = None
    up = None
    uptime = None
    if gateway != None:
        gid = as_text(dget(gateway, "id", ""))
        if gid != "":
            sresp = api_get(base + "/sites/" + site_id + "/devices/" + gid + "/statistics/latest", key, TTL_LIVE)
            if sresp.status_code == 200:
                sb = resp_json(sresp)
                uplink = dget(sb, "uplink")
                down = as_num(dget(uplink, "rxRateBps"))
                up = as_num(dget(uplink, "txRateBps"))
                uptime = as_num(dget(sb, "uptimeSec"))

    data = {
        "origin": origin,
        "host": host,
        "devices": devices,
        "clients": clients,
        "total": total,
        "wireless": wireless,
        "wired": wired,
        "gateway": gateway,
        "down": down,
        "up": up,
        "uptime": uptime,
        "classic": None,
        "top": None,
        "daily": None,
        "site_ref": "default",
        "site_id": site_id,
    }

    # Classic API extras: per-client traffic, WAN IP, ISP, latency. Optional.
    site_ref = "default"
    if len(site_list) > 0:
        site_ref = as_text(dget(site_list[0], "internalReference", "default")) or "default"
    data["site_ref"] = site_ref
    if config.bool("use_classic", True):
        hresp = api_get(origin + CLASSIC_PATH + site_ref + "/stat/health", key, TTL_LIVE)
        if hresp.status_code == 200:
            hb = resp_json(hresp)
            if hb != None:
                data["classic"] = as_list(dget(hb, "data", []))
        if config.bool("show_top", True) or config.bool("show_ap", True) or config.bool("show_weak", True) or config.bool("show_topology", True):
            sresp = api_get(origin + CLASSIC_PATH + site_ref + "/stat/sta", key, TTL_LIVE)
            if sresp.status_code == 200:
                sb = resp_json(sresp)
                if sb != None:
                    data["top"] = as_list(dget(sb, "data", []))
        if config.bool("show_ap", True):
            data["daily"] = daily_report(origin, site_ref, key)
    return (data, None)

def classic_sub(data, name):
    for s in as_list(data.get("classic")):
        if dget(s, "subsystem") == name:
            return s
    return None

# ---------------------------------------------------------------- screens

def clients_frames(data, n):
    th = data_theme(data)
    L = th["labels"]
    PINK = th["colors"]["PINK"]
    CYAN = th["colors"]["CYAN"]
    WHITE = th["colors"]["WHITE"]
    frames = []
    total = data["total"]
    wl = data["wireless"]
    wd = data["wired"]
    for f in range(n):
        shown = total
        if f < 8:
            shown = total * (f + 1) // 8
        big_cols = [CYAN]
        body_kids = [
            render.Row(cross_align = "end", children = [
                txt("%d" % shown, big_cols[(f // 4) % len(big_cols)], "6x13"),
                render.Padding(pad = (2, 0, 0, 2), child = txt(L["clients_count"], WHITE)),
            ]),
            render.Box(height = 1),
            render.Row(children = [
                txt(L["wifi"], CYAN),
                txt("%d" % wl, WHITE),
                txt(L["wired"], PINK),
                txt("%d" % wd, WHITE),
            ]),
        ]

        # split bar
        bar_w = 60
        share = 0
        if total > 0:
            share = bar_w * wl // total
        prog = min(f + 1, 8)
        fill = share * prog // 8
        rest = bar_w * prog // 8 - fill
        bar = render.Row(children = [
            render.Box(width = fill, height = 3, color = CYAN),
            render.Box(width = rest, height = 3, color = PINK),
            render.Box(width = bar_w - fill - rest, height = 3, color = "#242424"),
        ])
        body = render.Column(cross_align = "center", children = body_kids + [render.Box(height = 1), bar])
        frames.append(screen(L["clients"], CYAN, render.Padding(pad = (0, 1, 0, 0), child = body), f, 3, PINK, th = th))
    return frames

def top_rows(data):
    th = data_theme(data)
    L = th["labels"]
    rows = []
    sta = data.get("top")
    if sta != None:
        for c in sta:
            if type(c) != "dict":
                continue
            rate = as_num(dget(c, "bytes-r"))
            if rate == None:
                rate = (as_num(dget(c, "rx_bytes-r")) or 0) + (as_num(dget(c, "tx_bytes-r")) or 0)
            name = as_text(dget(c, "name")) or as_text(dget(c, "hostname")) or as_text(dget(c, "oui")) or (L["unknown"].lower() if th["sparkles"] == "full" else L["unknown"])
            rows.append((rate * 8, name, dget(c, "is_wired", False) == True))
        rows = sorted(rows, key = lambda r: r[0], reverse = True)
        return (rows[:3], True)

    # Fallback: classic API unavailable. Show the freshest arrivals instead.
    now = time.now().unix
    for c in data["clients"]:
        ts = as_text(dget(c, "connectedAt"))
        age = 1e12
        if ts != "":
            age = now - time.parse_time(ts).unix
        name = as_text(dget(c, "name")) or (L["unknown"].lower() if th["sparkles"] == "full" else L["unknown"])
        rows.append((age, name, dget(c, "type") == "WIRED"))
    rows = sorted(rows, key = lambda r: r[0])
    return (rows[:3], False)

def top_frames(data, n):
    th = data_theme(data)
    L = th["labels"]
    PINK = th["colors"]["PINK"]
    YELLOW = th["colors"]["YELLOW"]
    WHITE = th["colors"]["WHITE"]
    DIM = th["colors"]["DIM"]
    rows, by_traffic = top_rows(data)
    frames = []
    for f in range(n):
        lines = [render.Box(height = 1)]
        for i, r in enumerate(rows):
            if f < 3 + i * 3:
                continue
            name = upper(pretty_name(r[1]))
            if by_traffic:
                val = fmt_rate(r[0])
            else:
                val = fmt_uptime(r[0]) if r[0] < 1e11 else ""
            medal = ["1", "2", "3"][i]
            lines.append(row64(name, val, WHITE, PINK, height = 8, prefix = medal, prefix_color = YELLOW))
        if len(rows) == 0:
            lines.append(txt(L["no_clients"], DIM))
        title = L["top"] if by_traffic else L["recent"]
        frames.append(screen(title, YELLOW, render.Column(children = lines), f, 2, PINK, th = th))
    return frames

HOUR_SLOTS = 12
HOUR_STEP = 300
ROLL_GAP = 240

def report_rows(origin, site_ref, key, report, start_ms, end_ms):
    payload = {
        "attrs": ["time", "wan-rx_bytes", "wan-tx_bytes"],
        "start": start_ms,
        "end": end_ms,
    }
    r = http.post(
        origin + CLASSIC_PATH + site_ref + "/stat/report/" + report,
        body = json.encode(payload),
        headers = {"X-API-KEY": key, "Accept": "application/json", "Content-Type": "application/json"},
        ttl_seconds = 120,
    )
    if r.status_code != 200:
        return None
    rows = dget(resp_json(r), "data")
    if type(rows) != "list":
        return None
    return rows

def dashboard_hour(origin, site_ref, key):
    """Newer UniFi Network firmware: 5-minute WAN peak rates from the v2 dashboard feed."""
    r = api_get(origin + "/proxy/network/v2/api/site/" + site_ref + "/aggregated-dashboard", key, 120, {"historySeconds": "3600"})
    if r.status_code != 200:
        return None
    groups = dget(dget(resp_json(r), "wan_activity"), "activity_by_network_group")
    if type(groups) != "dict":
        return None
    now = time.now().unix
    end_slot = (now // HOUR_STEP) * HOUR_STEP
    first_slot = end_slot - (HOUR_SLOTS - 1) * HOUR_STEP
    down = [None] * HOUR_SLOTS
    up = [None] * HOUR_SLOTS
    found = 0
    for g in groups.values():
        hist = dget(g, "history")
        if type(hist) != "list":
            continue
        for row in hist:
            if type(row) != "dict":
                continue
            t = as_num(dget(row, "timestamp"))
            if t == None:
                continue
            if t > 100000000000:
                t = t // 1000
            idx = int((t - first_slot) // HOUR_STEP)
            if idx < 0 or idx >= HOUR_SLOTS:
                continue
            rx = as_num(dget(row, "max_rx_rate_bps"))
            tx = as_num(dget(row, "max_tx_rate_bps"))
            if rx == None:
                rx = as_num(dget(row, "avg_rx_rate_bps"))
            if tx == None:
                tx = as_num(dget(row, "avg_tx_rate_bps"))
            if rx == None and tx == None:
                continue
            if down[idx] == None and up[idx] == None:
                found += 1
            if rx != None:
                down[idx] = (down[idx] or 0) + max(0, rx) / 1000000.0
            if tx != None:
                up[idx] = (up[idx] or 0) + max(0, tx) / 1000000.0
    if found < 2:
        return None
    return (down, up)

def report_hour(origin, site_ref, key):
    """Last 60 minutes of WAN traffic as 12 five-minute slots of (down Mbps, up Mbps), or None."""
    dash = dashboard_hour(origin, site_ref, key)
    if dash != None:
        return dash
    now = time.now().unix
    end_slot = (now // HOUR_STEP) * HOUR_STEP
    first_slot = end_slot - (HOUR_SLOTS - 1) * HOUR_STEP
    rows = report_rows(origin, site_ref, key, "5minutes.gw", (first_slot - HOUR_STEP) * 1000, now * 1000)
    if rows == None or len(rows) == 0:
        rows = report_rows(origin, site_ref, key, "5minutes.site", (first_slot - HOUR_STEP) * 1000, now * 1000)
    if rows == None or len(rows) == 0:
        return None
    down = [None] * HOUR_SLOTS
    up = [None] * HOUR_SLOTS
    found = 0
    for row in rows:
        if type(row) != "dict":
            continue
        t = as_num(dget(row, "time"))
        if t == None:
            continue
        if t > 100000000000:
            t = t // 1000
        idx = int((t - first_slot) // HOUR_STEP)
        if idx < 0 or idx >= HOUR_SLOTS:
            continue
        rx = as_num(dget(row, "wan-rx_bytes"))
        tx = as_num(dget(row, "wan-tx_bytes"))
        if rx == None and tx == None:
            continue

        # Bytes moved during the 5-minute bucket -> average megabits per second.
        down[idx] = max(0, rx or 0) * 8.0 / HOUR_STEP / 1000000
        up[idx] = max(0, tx or 0) * 8.0 / HOUR_STEP / 1000000
        found += 1
    if found < 2:
        return None
    return (down, up)

def rolling_hour(host, down_bps, up_bps):
    """Fallback: keep an hour of live-rate samples (Mbps) in the cache, bucketed into 5-minute slots."""
    key = "unifi_ult_hour_%s" % hash.md5(host)[:10]
    now = time.now().unix
    samples = []
    stored = cache.get(key)
    if type(stored) == "string" and stored != "":
        for part in stored.split(","):
            bits = part.split(":")
            if len(bits) == 3 and bits[0].isdigit() and bits[1].isdigit() and bits[2].isdigit():
                t = int(bits[0])
                if now - t <= 3600 + HOUR_STEP and t <= now + 60:
                    samples.append((t, int(bits[1]), int(bits[2])))
    if down_bps != None or up_bps != None:
        d = int(max(0, down_bps or 0) * 1000)
        u = int(max(0, up_bps or 0) * 1000)
        if len(samples) > 0 and samples[-1][0] // HOUR_STEP == now // HOUR_STEP:
            samples[-1] = (samples[-1][0], d, u)
        else:
            samples.append((now, d, u))
        cache.set(key, ",".join(["%d:%d:%d" % s for s in samples]), ttl_seconds = 7200)

    end_slot = (now // HOUR_STEP) * HOUR_STEP
    first_slot = end_slot - (HOUR_SLOTS - 1) * HOUR_STEP
    sums = [[0, 0, 0] for _ in range(HOUR_SLOTS)]
    for t, d, u in samples:
        idx = int((t - first_slot) // HOUR_STEP)
        if idx < 0 or idx >= HOUR_SLOTS:
            continue
        sums[idx][0] += d
        sums[idx][1] += u
        sums[idx][2] += 1
    down = []
    up = []
    for s in sums:
        if s[2] == 0:
            down.append(None)
            up.append(None)
        else:
            # stored as bits per second * 1000
            down.append(s[0] / s[2] / 1000 / 1000000)
            up.append(s[1] / s[2] / 1000 / 1000000)
    return (down, up)

def hour_series(data, key, use_classic, live_down, live_up):
    series = None
    if use_classic:
        series = report_hour(data["origin"], data["site_ref"], key)
    if series == None:
        series = rolling_hour(data["host"], live_down, live_up)
    down = list(series[0])
    up = list(series[1])
    known = 0
    for i in range(len(down)):
        if down[i] != None or up[i] != None:
            known += 1
    if known == 1:
        for vals in (down, up):
            present = [v for v in vals if v != None]
            if len(present) > 0:
                for i in range(len(vals)):
                    vals[i] = present[0]
    return (down, up, known)

def live_rates(data):
    down = as_num(data.get("down"))
    up = as_num(data.get("up"))
    wan = classic_sub(data, "wan")
    if wan == None:
        wan = classic_sub(data, "www")
    if wan != None:
        if down == None:
            rx = as_num(dget(wan, "rx_bytes-r"))
            if rx != None:
                down = rx * 8
        if up == None:
            tx = as_num(dget(wan, "tx_bytes-r"))
            if tx != None:
                up = tx * 8
    if down != None:
        down = max(0, down)
    if up != None:
        up = max(0, up)
    return (down, up)

def previous_live(host, down, up):
    key = "unifi_ult_live_prev_" + hash.md5(host)[:10]
    prev = [0, 0]
    stored = cache.get(key)
    if type(stored) == "string" and stored != "":
        parsed = json.decode(stored, None)
        if type(parsed) == "list" and len(parsed) == 2:
            for i in range(2):
                v = as_num(parsed[i])
                if v != None:
                    prev[i] = max(0, v)
    current = [down if down != None else prev[0], up if up != None else prev[1]]
    cache.set(key, json.encode(current), ttl_seconds = 86400)
    return prev

def hour_number(mbps):
    if mbps == None:
        return "--"
    if mbps <= 0:
        return "0"
    if mbps < 0.1:
        return "<.1"
    if mbps < 10:
        tenths = int(mbps * 10 + 0.5)
        if tenths < 100:
            return "%d.%d" % (tenths // 10, tenths % 10)
        return "10"
    if mbps < 10000:
        return "%d" % int(mbps + 0.5)
    return "%dK" % int(mbps / 1000 + 0.5)

def place(x, y, child):
    return render.Padding(pad = (x, y, 0, 0), child = child)

def direction_arrow(upward, color):
    rows = ["..#..", ".###.", "#.#.#", "..#..", "..#.."]
    if not upward:
        rows = list(reversed(rows))
    return render.Column(children = [
        render.Row(children = [
            render.Box(width = 1, height = 1, color = color) if ch == "#" else render.Box(width = 1, height = 1, color = "#000000")
            for ch in row.elems()
        ])
        for row in rows
    ])

def ease(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)

def lerp_live(a, b, t):
    if b == None:
        return None
    return a + (b - a) * t

def chart_bitmap():
    return [[None for _ in range(64)] for _ in range(32)]

def chart_set(bm, x, y, color):
    if 0 <= x and x < 64 and 0 <= y and y < 32:
        bm[y][x] = color

def chart_render(bm):
    out = [render.Box(width = 64, height = 32, color = "#000000")]
    for y in range(32):
        x = 0
        row = bm[y]
        for start in range(64):
            if start != x:
                continue
            color = row[start]
            end = start + 1
            if color != None:
                for k in range(start + 1, 64):
                    if k != end or row[k] != color:
                        break
                    end = k + 1
                out.append(place(start, y, render.Box(width = end - start, height = 1, color = color)))
            x = end
    return out

def traffic_colors(th):
    c = th["colors"]
    if th["sparkles"] == "full":
        # Bright, cheerful colors for the extra traffic screens.
        return {
            "down": "#62DC83",
            "up": "#FF8F70",
            "down_edge": "#C5F5CF",
            "up_edge": "#FFD0BD",
            "track": "#303D36",
            "track_up": "#45332F",
            "grid": "#263C32",
            "label": "#C8C8C8",
            "peak": "#FFE066",
        }
    return {
        "down": c["down"],
        "up": c["up"],
        "down_edge": c["down_edge"],
        "up_edge": c["up_edge"],
        "track": c["traffic_track"],
        "track_up": c["traffic_track_up"],
        "grid": c["traffic_grid"],
        "label": c["traffic_label"],
        "peak": c["traffic_peak"],
    }

def traffic_scale(v):
    if v <= 0:
        return 1.0
    for candidate in [0.1, 0.2, 0.4, 1, 2, 4, 6, 8, 10, 20, 40, 50, 60, 80, 100, 200, 250, 300, 400, 500, 600, 800, 1000, 2000, 3000, 4000, 5000, 6000, 8000, 10000, 20000, 50000, 100000]:
        if v <= candidate:
            return float(candidate)
    return float(v) * 1.1

def traffic_scale_label(v):
    if v >= 1000:
        if v < 10000 and int(v) % 1000 != 0:
            return "%d.%dK" % (int(v // 1000), int((v % 1000) // 100))
        return "%dK" % int(v / 1000 + 0.5)
    if v == int(v):
        return "%d" % int(v)
    if v < 1:
        return {(0): "0", 1: ".1", 2: ".2", 3: ".3", 4: ".4", 5: ".5", 6: ".6", 7: ".7", 8: ".8", 9: ".9"}.get(int(v * 10 + 0.5), "0")
    return hour_number(v)

def traffic_history(data, key, use_classic):
    cached = data.get("_traffic_history")
    if cached != None:
        return cached
    d, u = live_rates(data)
    result = hour_series(data, key, use_classic, d, u)
    data["_traffic_history"] = result
    return result

def live_mini_arrow(kids, x, y, upward, color):
    rows = ["..#..", ".###.", "#.#.#", "..#..", "..#.."]
    if not upward:
        rows = ["..#..", "..#..", "#.#.#", ".###.", "..#.."]
    for j, row in enumerate(rows):
        for i, ch in enumerate(row.elems()):
            if ch == "#":
                kids.append(place(x + i, y + j, px(color)))

def live_angle(ratio):
    return (-30.0 + 240.0 * max(0.0, min(1.0, ratio))) * 3.141592653589793 / 180.0

def live_round(v):
    return int(v + 0.5) if v >= 0 else -int(-v + 0.5)

def live_make_arc():
    arc = []
    for y in range(21):
        for x in range(31):
            dx = x - 15
            dy = 13 - y
            r2 = dx * dx + dy * dy
            if r2 >= 134.56 and r2 <= 182.25:
                a = math.atan2(dy, -dx) * 180.0 / 3.141592653589793
                if a < -90:
                    a += 360
                t = (a + 30.0) / 240.0
                if t >= -0.015 and t <= 1.015:
                    arc.append((x, y, int(max(0.0, min(1.0, t)) * 100 + 0.5)))
    return arc

LIVE_ARC = live_make_arc()

def live_gauge(bm, side, value, scale, tc, mode):
    offset = 0 if side == 0 else 33
    name = "down" if side == 0 else "up"
    color = tc[name]
    track = tc["track"] if side == 0 else tc["track_up"]
    ratio = 0.0 if value == None else max(0.0, min(1.0, float(value) / scale))
    level = int(ratio * 240 + 0.5)
    for x, y, pos in LIVE_ARC:
        filled = value != None and value > 0 and pos <= ratio * 100 + 0.5
        col = color if filled else track
        if filled and mode != "none" and pos >= ratio * 100 - 4:
            col = tc[name + "_edge"]
        chart_set(bm, offset + x, y, col)
    for j in range(5):
        a = live_angle(j / 4.0)
        x = live_round(15 - 10 * math.cos(a))
        y = live_round(13 - 10 * math.sin(a))
        tick_color = tc["label"]
        if mode != "none":
            if value != None and j * 25 <= ratio * 100 + 1:
                tick_color = tc[name + "_edge"]
            else:
                tick_color = tc["grid"]
        chart_set(bm, offset + x, y, tick_color)
    if value != None:
        a = live_angle(level / 240.0)
        ca = math.cos(a)
        sa = math.sin(a)
        ex = live_round(15 - 9.5 * ca)
        ey = live_round(13 - 9.5 * sa)
        history_line_offset(bm, offset, 15, 13, ex, ey, WHITE)
    chart_set(bm, offset + 15, 13, color if value != None else tc["label"])
    for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
        chart_set(bm, offset + 15 + dx, 13 + dy, color if value != None else tc["label"])

def live_samples(data, prev, ld, lu):
    """Return timestamped recent readings; normal refreshes only have two."""
    now = time.now().unix
    key = "unifi_ult_recent_live_" + hash.md5(data["host"])[:10]
    stored = cache.get(key)
    recent = []
    if type(stored) == "string" and stored != "":
        parsed = json.decode(stored, None)
        for item in as_list(parsed):
            if type(item) == "list" and len(item) == 3:
                t = as_num(item[0])
                if t != None and now - 15 <= t and t < now:
                    if as_num(item[1]) != None and as_num(item[2]) != None:
                        recent.append([t, item[1], item[2]])
    current = [now, ld if ld != None else prev[0], lu if lu != None else prev[1]]
    saved = recent + [current]
    cache.set(key, json.encode(saved[-8:]), ttl_seconds = 120)

    # If no intermediate samples were captured, glide from the previous
    # refresh to this one. These intermediate frames are interpolated.
    if len(recent) >= 2:
        span = float(now - recent[0][0])
        points = []
        for t, d, u in saved:
            points.append(((t - recent[0][0]) / span, d, u))
        return points
    return [(0.0, prev[0], prev[1]), (1.0, current[1], current[2])]

def speed_frames(data, delay = 200):
    th = data_theme(data)
    tc = traffic_colors(th)
    mode = th["sparkles"]
    live_down, live_up = live_rates(data)
    prev = previous_live(data["host"], live_down, live_up)
    ld = live_down / 1000000.0 if live_down != None else None
    lu = live_up / 1000000.0 if live_up != None else None
    points = live_samples(data, [prev[0] / 1000000.0, prev[1] / 1000000.0], ld, lu)
    maximum = 0.0
    for p in points:
        if ld != None:
            maximum = max(maximum, p[1])
        if lu != None:
            maximum = max(maximum, p[2])
    scale = traffic_scale(maximum)
    count = (15000 + delay // 2) // delay
    frames = []
    memo = {}
    for f in range(count):
        t = float(f) / (count - 1)

        # Leave a short pause on the latest measurement.
        travel = min(1.0, t / 0.9)
        d = points[-1][1]
        u = points[-1][2]
        for j in range(len(points) - 1):
            a = points[j]
            b = points[j + 1]
            if travel <= b[0] or j == len(points) - 2:
                local = (travel - a[0]) / max(0.0001, b[0] - a[0])
                e = ease(local)
                d = a[1] + (b[1] - a[1]) * e
                u = a[2] + (b[2] - a[2]) * e
                break
        dcur = d if ld != None else None
        ucur = u if lu != None else None
        dn = hour_number(dcur)
        un = hour_number(ucur)
        di = int(max(0.0, min(1.0, float(dcur or 0) / scale)) * 240 + 0.5)
        ui = int(max(0.0, min(1.0, float(ucur or 0) / scale)) * 240 + 0.5)
        progress = int(t * 62 + 0.5)
        spark = -1
        if mode != "none":
            spark = (f * delay // 800) % 4

        fk = (dn, un, di, ui, progress, spark)
        if fk not in memo:
            bm = chart_bitmap()
            live_gauge(bm, 0, dcur, scale, tc, mode)
            live_gauge(bm, 1, ucur, scale, tc, mode)
            if mode == "full":
                for y in range(3, 18, 3):
                    chart_set(bm, 31, y, tc["grid"])
            if mode != "none" and spark >= 0:
                # Small accents in the unused upper corners.
                chart_set(bm, 0 if spark % 2 == 0 else 63, 0, tc["peak"] if spark < 2 else tc["down_edge"])
                if mode == "full":
                    chart_set(bm, 63 if spark % 2 == 0 else 0, 20, tc["up_edge"])
            kids = chart_render(bm)
            for side, text in enumerate([dn, un]):
                left = 0 if side == 0 else 33
                color = tc["down"] if side == 0 else tc["up"]
                width = 6 + width_px(text)
                x = left + max(0, (31 - width) // 2)
                live_mini_arrow(kids, x, 21, side == 1, color)
                kids.append(place(x + 6, 21, txt(text, WHITE)))
            kids.append(place(1, 27, txt("Down" if mode != "full" else "DOWN", tc["down"])))
            up_label = "Up" if mode != "full" else "UP"
            kids.append(place(63 - width_px(up_label), 27, txt(up_label, tc["up"])))
            kids.append(place((64 - width_px("Mbps")) // 2, 27, txt("Mbps", tc["label"])))
            memo[fk] = render.Stack(children = kids)
        frames.append(memo[fk])
    return frames

def history_line_offset(bm, offset, x0, y0, x1, y1, color):
    history_line(bm, x0 + offset, y0, x1 + offset, y1, color)

def history_line(bm, x0, y0, x1, y1, color):
    dx = abs(x1 - x0)
    dy = -abs(y1 - y0)
    sx = 1 if x0 < x1 else -1
    sy = 1 if y0 < y1 else -1
    err = dx + dy
    x = x0
    y = y0
    for _ in range(dx - dy + 2):
        chart_set(bm, x, y, color)
        if x == x1 and y == y1:
            break
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x += sx
        if e2 <= dx:
            err += dx
            y += sy

def history_frames(data, key, use_classic, n = 25):
    th = data_theme(data)
    tc = traffic_colors(th)
    L = th["labels"]
    mode = th["sparkles"]
    down, up, known = traffic_history(data, key, use_classic)
    label = tc["label"]

    if known == 0:
        kids = [render.Box(width = 64, height = 32, color = "#000000")]
        kids.append(place(1, 0, txt(L["history_title"], tc["down"])))
        for y, msg in [(12, L["no_data1"]), (20, L["no_data2"])]:
            kids.append(place(max(0, (64 - width_px(msg)) // 2), y, txt(msg, label)))
        return [render.Stack(children = kids) for _ in range(n)]

    peak = 0.0
    peak_i = -1
    for vals in [down, up]:
        for i, v in enumerate(vals):
            if v != None and (peak_i < 0 or v > peak):
                peak = v
                peak_i = i
    scale = traffic_scale(peak)
    top_label = traffic_scale_label(scale)
    mid_label = traffic_scale_label(scale / 2)
    left = max(width_px(top_label), width_px(mid_label)) + 2
    left = max(left, 7)
    right = 62
    top = 7
    bottom = 25

    def ypos(v):
        return bottom - int((bottom - top) * max(0.0, min(1.0, float(v) / scale)) + 0.5)

    xs = [left + int((right - left) * i / (HOUR_SLOTS - 1) + 0.5) for i in range(HOUR_SLOTS)]
    peak_text = L["peak"] + " " + hour_number(peak)

    header = []

    # Compact legend: colored arrows for download and upload.
    live_mini_arrow(header, 1, 0, False, tc["down"])
    live_mini_arrow(header, 7, 0, True, tc["up"])

    title = L["history_title"]
    available = 63 - width_px(peak_text) - 3 - 14
    if width_px(title) <= available:
        header.append(place(14, 0, txt(title, label)))
    header.append(place(63 - width_px(peak_text), 0, txt(peak_text, tc["peak"])))

    footer = [
        place(left, 27, txt("-60m", label)),
        place(63 - width_px("now"), 27, txt("now", label)),
    ]
    unit_left = left + width_px("-60m") + 2
    unit_right = 63 - width_px("now") - 2
    if width_px("Mbps") <= unit_right - unit_left:
        footer.append(place(unit_left + (unit_right - unit_left - width_px("Mbps")) // 2, 27, txt("Mbps", label)))
    else:
        # Wider axis: shorten the start label and retain the unit.
        footer[0] = place(0, 27, txt("-1h", label))
        unit_left = width_px("-1h") + 2
        footer.append(place(unit_left + max(0, (unit_right - unit_left - width_px("Mbps")) // 2), 27, txt("Mbps", label)))

    axis = [
        place(left - 2 - width_px(top_label), top - 1, txt(top_label, label)),
        place(left - 2 - width_px(mid_label), (top + bottom) // 2 - 2, txt(mid_label, label)),
        place(left - 2 - width_px("0"), bottom - 4, txt("0", label)),
    ]

    def draw(reveal, marker = -1):
        bm = chart_bitmap()
        mid = (top + bottom) // 2
        for x in range(left, right + 1):
            chart_set(bm, x, top, tc["grid"] if x % 2 == 0 else None)
            chart_set(bm, x, mid, tc["grid"] if x % 2 == 0 else None)
            chart_set(bm, x, bottom, tc["grid"])
        for gy in [top, mid, bottom]:
            chart_set(bm, left - 1, gy, tc["grid"])
        limit = left + int((right - left) * reveal + 0.5)

        # Render both series completely, then clip to the reveal boundary.
        for si, vals in enumerate([down, up]):
            color = tc["down"] if si == 0 else tc["up"]
            line = chart_bitmap()
            for i, v in enumerate(vals):
                if v == None:
                    continue
                y = ypos(v)
                chart_set(line, xs[i], y, color)
                if i + 1 < len(vals) and vals[i + 1] != None:
                    history_line(line, xs[i], y, xs[i + 1], ypos(vals[i + 1]), color)
            for y in range(32):
                for x in range(left, limit + 1):
                    if line[y][x] != None:
                        bm[y][x] = line[y][x]

        if reveal >= 1.0:
            if peak > 0 and peak_i >= 0:
                chart_set(bm, xs[peak_i], ypos(peak), tc["peak"])
            if marker >= 0:
                mx = xs[marker]
                for si, vals in enumerate([down, up]):
                    if vals[marker] != None:
                        my = ypos(vals[marker])
                        col = tc["down_edge"] if si == 0 else tc["up_edge"]
                        chart_set(bm, mx, my, col)
                        if mode == "full":
                            for ox, oy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                                if left <= mx + ox and mx + ox <= right and top <= my + oy and my + oy <= bottom:
                                    chart_set(bm, mx + ox, my + oy, col)
        return render.Stack(children = chart_render(bm) + header + axis + footer)

    frames = []
    memo = {}
    reveal_n = 4 if mode == "none" else (7 if mode == "light" else 8)
    reveal_n = min(reveal_n, max(1, n // 2))
    for f in range(n):
        if f < reveal_n:
            step = f + 1
            marker = -1
        else:
            step = reveal_n
            marker = -1
            if mode != "none":
                every = 2 if mode == "light" else 1
                marker = ((f - reveal_n) // every) % HOUR_SLOTS

                # Playful pauses after one sweep through the hour.
                if mode == "light" and (f - reveal_n) // every >= HOUR_SLOTS:
                    marker = -1
        fk = (step, marker)
        if fk not in memo:
            progress = ease(float(step) / reveal_n) if step < reveal_n else 1.0
            memo[fk] = draw(progress, marker)
        frames.append(memo[fk])
    return frames

# ---------------------------------------------------------------- weakest clients

def weakest_frames(data, n):
    sta = data.get("top")
    if sta == None:
        return []
    th = data_theme(data)
    c = th["colors"]
    L = th["labels"]
    clients = []
    for item in as_list(sta):
        if type(item) != "dict" or dget(item, "is_wired", False) == True:
            continue
        score = as_num(dget(item, "satisfaction"))
        if score == None or score < 0 or score > 100:
            continue
        if score < 80:
            name = as_text(dget(item, "name")) or as_text(dget(item, "hostname")) or as_text(dget(item, "oui")) or L["unknown"]
            signal = as_num(dget(item, "signal"))
            clients.append((score, pretty_name(name), signal))
    clients = sorted(clients, key = lambda x: x[0])[:3]
    frames = []
    for f in range(n):
        lines = []
        if len(clients) == 0:
            lines = [
                render.Box(height = 8),
                render.Row(expanded = True, main_align = "center", children = [txt(L["weak_good"], c["LIME"])]),
            ]
        else:
            lines.append(render.Box(height = 1))
            for i, entry in enumerate(clients):
                score, name, signal = entry
                if f < 1 + i * 2:
                    lines.append(render.Box(width = 64, height = 8, color = "#000000"))
                    continue
                col = c["RED"] if score < 50 else (c["YELLOW"] if score < 70 else c["LIME"])

                # Reserve fixed right-hand space for a two-digit score.
                sig = "%ddBm" % int(signal) if signal != None else ""
                score_s = "%d" % int(score)
                tail = score_s

                # Signal is shown only when the name still has reasonable room.
                if signal != None and width_px(sig + " " + score_s) + 5 + min(width_px(name), 23) <= 62:
                    tail = sig + " " + score_s
                name_s = fit(name, max(7, 62 - width_px(tail) - 5))
                row = render.Stack(children = [
                    render.Box(width = 64, height = 8, color = "#000000"),
                    place(1, 0, txt(name_s, WHITE)),
                    place(63 - width_px(tail), 0, txt(tail, col)),
                ])
                lines.append(row)
        frames.append(screen(L["weak"], c["ORANGE"], render.Column(children = lines), f, 1, c["YELLOW"], th = th))
    return frames

def wan_info(data):
    info = {"status": None, "ip": "", "isp": "", "latency": None, "uptime": data["uptime"]}
    gw = data["gateway"]
    if gw != None:
        info["status"] = "ok" if dget(gw, "state") == "ONLINE" else "down"
        ip = as_text(dget(gw, "ipAddress"))
        if ip != "" and not ip.startswith("10.") and not ip.startswith("192.168."):
            info["ip"] = ip
    wan = classic_sub(data, "wan")
    www = classic_sub(data, "www")
    if wan != None:
        st = as_text(dget(wan, "status"))
        if st != "":
            # "warning" means one of several WAN slots is empty or down, not an outage.
            info["status"] = "down" if st in ("error", "down", "critical") else "ok"
        info["ip"] = as_text(dget(wan, "wan_ip")) or info["ip"]
        info["isp"] = as_text(dget(wan, "isp_name"))
        lat = as_num(dget(dget(wan, "uptime_stats", {}), "WAN", {}).get("latency_average") if type(dget(dget(wan, "uptime_stats", {}), "WAN")) == "dict" else None)
        if lat != None:
            info["latency"] = lat
    if www != None:
        if info["latency"] == None:
            info["latency"] = as_num(dget(www, "latency"))

        # Real internet reachability wins over WAN slot health.
        if dget(www, "status") == "ok":
            info["status"] = "ok"
        elif info["status"] == None:
            info["status"] = "down"
        if info["uptime"] == None:
            info["uptime"] = as_num(dget(www, "uptime"))
    return info

def wan_frames(data, n):
    th = data_theme(data)
    L = th["labels"]
    LIME = th["colors"]["LIME"]
    YELLOW = th["colors"]["YELLOW"]
    WHITE = th["colors"]["WHITE"]
    DIM = th["colors"]["DIM"]
    RED = th["colors"]["RED"]
    info = wan_info(data)
    frames = []
    ok = info["status"] != "down"
    isp = upper(info["isp"].replace(" Cable", ""))
    for f in range(n):
        if ok:
            title = L["wan_ok"]
            tcol = LIME
        else:
            title = L["wan_down"]
            tcol = RED
        lines = []
        ip = info["ip"]
        if ip != "":
            shown = ip
            if f < len(ip):
                shown = ip[:f + 1]
            lines.append(txt(shown, WHITE))
        elif isp == "":
            lines.append(txt(L["wan_none"], DIM))
        if isp != "":
            lines.append(txt(shorten(isp, 18), YELLOW))
        bits = []
        if info["latency"] != None:
            bits.append("%dMS" % int(info["latency"]))
        if info["uptime"] != None:
            bits.append("UP " + fmt_uptime(info["uptime"]))
        if len(bits) > 0:
            lat_col = LIME
            if info["latency"] != None and info["latency"] > 100:
                lat_col = YELLOW
            row = []
            if info["latency"] != None:
                row.append(txt("%dMS " % int(info["latency"]), lat_col))
            if info["uptime"] != None:
                row.append(txt("UP " + fmt_uptime(info["uptime"]), YELLOW))
            lines.append(render.Row(children = row))
        if not ok:
            lines = [txt(L["wan_check"], RED)]
            if L["wan_extra"] != "":
                lines.append(txt(L["wan_extra"], RED))
        frames.append(screen(title, tcol, render.Column(cross_align = "center", children = lines), f, 3 if ok else 0, YELLOW if ok else RED, th = th))
    return frames

def devices_frames(data, n):
    th = data_theme(data)
    L = th["labels"]
    LIME = th["colors"]["LIME"]
    ORANGE = th["colors"]["ORANGE"]
    WHITE = th["colors"]["WHITE"]
    devs = data["devices"]
    total = len(devs)
    online = len([d for d in devs if dget(d, "state") == "ONLINE"])
    frames = []
    for f in range(n):
        head_col = LIME if online == total else ORANGE
        kids = [render.Row(cross_align = "center", children = [
            txt("%d/%d " % (online, total), head_col, "5x8"),
            txt(L["dev_ok"] if online == total else L["dev_bad"], WHITE),
        ])]
        start = 0
        if total > 2:
            start = ((f // 10) * 2) % (total + (total % 2))
        shown = devs[start:start + 2]
        if len(shown) < 2 and start > 0:
            shown = shown + devs[:2 - len(shown)]
        for d in shown:
            up = dget(d, "state") == "ONLINE"
            dot = "*" if up else "x"
            if up and f % 6 == 0 and th["animated_devices"]:
                dot = "+"
            name_limit = 10
            if not up and th["sparkles"] != "full":
                name_limit = 8
            name = upper(shorten(as_text(dget(d, "name")) or as_text(dget(d, "model")), name_limit))
            kids.append(render.Row(children = [
                txt(dot + " ", LIME if up else ORANGE),
                txt(name, WHITE),
                txt(" OK" if up else " DOWN", LIME if up else ORANGE),
            ]))
        frames.append(screen(L["devices"], LIME if online == total else ORANGE, render.Padding(pad = (2, 0, 0, 0), child = render.Column(children = kids)), f, th = th))
    return frames

# ---------------------------------------------------------------- traffic + updates

def client_name(c, unknown = "Mystery"):
    return as_text(dget(c, "name")) or as_text(dget(c, "hostname")) or as_text(dget(c, "local_dns_record")) or as_text(dget(c, "oui")) or unknown

def width_px(s):
    """Tom-thumb characters advance 4 pixels each."""
    return max(0, len(s) * 4 - 1)

def fit(s, pixels):
    if width_px(s) <= pixels:
        return s
    chars = [c for c in s.codepoints()]
    for n in range(len(chars) - 1, 0, -1):
        candidate = "".join(chars[:n]).rstrip() + "."
        if width_px(candidate) <= pixels:
            return candidate
    return ""

def row64(left, right, left_color = WHITE, right_color = ACCENT, height = 6, prefix = "", prefix_color = LABEL):
    available = 62
    right_w = width_px(right) if right != "" else 0
    pre_w = width_px(prefix + " ") if prefix != "" else 0
    gap = 3 if right != "" else 0
    kids = []
    if prefix != "":
        kids.append(txt(prefix + " ", prefix_color))
    kids.append(txt(fit(left, available - right_w - pre_w - gap), left_color))
    return render.Box(width = 64, height = height, child = render.Padding(pad = (1, 0, 1, 0), child = render.Row(
        expanded = True,
        main_align = "space_between",
        cross_align = "start",
        children = [
            render.Row(children = kids),
            txt(right, right_color),
        ],
    )))

def fmt_bytes(v):
    if v < 1000:
        return "%dB" % int(v)
    if v < 1000000:
        return fmt_scaled(v, 1000, "KB")
    if v < 1000000000:
        return fmt_scaled(v, 1000000, "MB")
    if v < 1000000000000:
        return fmt_scaled(v, 1000000000, "GB")
    return fmt_scaled(v, 1000000000000, "TB")

def fmt_live(bps):
    if bps < 1000:
        return "%dbps" % int(bps)
    if bps < 1000000:
        return "%dkbps" % int(bps // 1000)
    if bps < 1000000000:
        return fmt_scaled(bps, 1000000, "Mbps").replace(".0Mbps", "Mbps")
    return fmt_scaled(bps, 1000000000, "Gbps").replace(".0Gbps", "Gbps")

def counter(c, a, b):
    x = as_num(dget(c, a))
    y = as_num(dget(c, b))
    if x == None and y == None:
        return None
    return (x or 0) + (y or 0)

def client_total_bytes(c):
    wifi = counter(c, "rx_bytes", "tx_bytes")
    wired = counter(c, "wired-rx_bytes", "wired-tx_bytes")
    if dget(c, "is_wired", False) == True and wired != None:
        return wired
    if wifi != None:
        return wifi
    return wired

def client_live(c):
    wifi = counter(c, "rx_bytes-r", "tx_bytes-r")
    wired = counter(c, "wired-rx_bytes-r", "wired-tx_bytes-r")
    if dget(c, "is_wired", False) == True and wired != None:
        return wired * 8
    if wifi != None:
        return wifi * 8
    if wired != None:
        return wired * 8
    r = as_num(dget(c, "bytes-r"))
    return r * 8 if r != None else 0

def daily_report(origin, site_ref, key):
    cache_key = "unifi_ult_24h_v3_" + hash.md5(origin + "/" + site_ref)[:10]
    cached = cache.get(cache_key)
    if type(cached) == "string" and cached != "":
        parsed = json.decode(cached, None)
        if type(parsed) == "dict":
            return parsed.get("rows")
    now = time.now().unix
    start = now - 86400

    # Start at the hour containing the beginning of the window, then keep
    # only complete hourly buckets inside the last 24 hours plus the current one.
    bucket_start = (start // 3600) * 3600
    if bucket_start < start:
        bucket_start += 3600
    payload = {
        "attrs": ["time", "rx_bytes", "tx_bytes"],
        "start": bucket_start * 1000,
        "end": now * 1000,
    }
    r = http.post(
        origin + CLASSIC_PATH + site_ref + "/stat/report/hourly.user",
        body = json.encode(payload),
        headers = {"X-API-KEY": key, "Accept": "application/json", "Content-Type": "application/json"},
        ttl_seconds = 0,
    )
    rows = None
    if r.status_code == 200:
        raw = dget(resp_json(r), "data")
        if type(raw) == "list":
            totals = {}
            for item in raw:
                if type(item) != "dict":
                    continue
                t = as_num(dget(item, "time"))
                if t != None and (t < bucket_start * 1000 or t > now * 1000):
                    continue
                ident = as_text(dget(item, "user")) or as_text(dget(item, "mac")) or as_text(dget(item, "oid"))
                if ident == "":
                    continue
                ident = ident.lower()
                amount = (counter(item, "rx_bytes", "tx_bytes") or 0) + (counter(item, "wired-rx_bytes", "wired-tx_bytes") or 0)
                totals[ident] = totals.get(ident, 0) + amount
            totals = {k: v for k, v in totals.items() if v > 0}
            if len(totals) > 0:
                rows = sorted([[k, v] for k, v in totals.items()], key = lambda x: x[1], reverse = True)[:1]
    ttl = 300 if rows != None else 60
    cache.set(cache_key, json.encode({"rows": rows}), ttl_seconds = ttl)
    return rows

def ap_frames(data, key, n):
    th = data_theme(data)
    L = th["labels"]
    CYAN = th["colors"]["CYAN"]
    PURPLE = th["colors"]["PURPLE"]
    WHITE = th["colors"]["WHITE"]
    LABEL = th["colors"]["LABEL"]
    sta = data.get("top")
    names = {}
    for c in data["clients"]:
        mac = as_text(dget(c, "macAddress")).lower()
        nm = as_text(dget(c, "name"))
        if mac != "" and nm != "":
            names[mac] = nm
    for c in as_list(sta):
        mac = as_text(dget(c, "mac")).lower()
        alias = as_text(dget(c, "name")) or as_text(dget(c, "hostname"))
        if mac != "" and alias != "":
            names[mac] = alias

    daily = data.get("daily")
    label24 = "Top 24h"
    first = None
    if daily != None and len(daily) > 0:
        ident, amount = daily[0][0], daily[0][1]
        nm = names.get(ident)
        if nm == None:
            r = http.post(
                data["origin"] + CLASSIC_PATH + data["site_ref"] + "/stat/alluser",
                body = json.encode({"type": "all", "conn": "all", "within": 24}),
                headers = {"X-API-KEY": key, "Accept": "application/json", "Content-Type": "application/json"},
                ttl_seconds = 300,
            )
            if r.status_code == 200:
                for c in as_list(dget(resp_json(r), "data", [])):
                    if as_text(dget(c, "mac")).lower() == ident:
                        nm = client_name(c, L["unknown"])
                        break
        if nm == None:
            nm = ident[-5:] if ":" in ident else L["unknown"]
        first = (nm, fmt_bytes(amount))
    elif sta != None:
        label24 = "Session"
        best = None
        for c in sta:
            if type(c) != "dict":
                continue
            amount = client_total_bytes(c)
            if amount != None and (best == None or amount > best[1]):
                best = (client_name(c, L["unknown"]), amount)
        if best != None:
            first = (best[0], fmt_bytes(best[1]))

    live = None
    if sta != None:
        best = None
        for c in sta:
            if type(c) != "dict":
                continue
            rate = client_live(c)
            if best == None or rate > best[1]:
                best = (client_name(c, L["unknown"]), rate)
        if best != None:
            live = (best[0], fmt_live(best[1]))

    kids = []
    for idx, entry in enumerate([(label24, first), ("Live", live)]):
        label, value = entry
        if idx == 1:
            kids.append(render.Box(height = 1))
        if value == None:
            kids.append(row64(label, "", LABEL))
            kids.append(row64(L["no_stats"] if sta == None else L["no_traffic"], "", WHITE))
        else:
            name = pretty_name(value[0])
            col = PURPLE if idx == 0 else CYAN
            kids.append(row64(label, value[1], col, col))
            kids.append(row64(name, "", WHITE))
    return [screen(L["traffic"], PURPLE, render.Padding(pad = (0, 1, 0, 0), child = render.Column(children = kids)), f, 1, CYAN, th = th) for f in range(n)]

def clean_version(v):
    s = as_text(v).strip()
    if s == "":
        return ""
    parts = s.split(".")
    if len(parts) > 3:
        return ".".join(parts[:3])
    return s

def fetch_updates(data, key, use_classic):
    origin = data["origin"]
    site_ref = data["site_ref"]
    items = []
    by_mac = {}
    for d in data["devices"]:
        if dget(d, "adopted", True) == False:
            continue
        flag = d.get("firmwareUpdatable")
        item = {
            "name": as_text(dget(d, "name")) or as_text(dget(d, "model")) or "Device",
            "pending": flag == True,
            "known": flag == True or flag == False,
            "version": "",
        }
        items.append(item)
        mac = as_text(dget(d, "macAddress")).lower()
        if mac != "":
            by_mac[mac] = item

    network_known = False
    if use_classic:
        r = api_get(origin + CLASSIC_PATH + site_ref + "/stat/device", key, 300)
        if r.status_code == 200:
            for d in as_list(dget(resp_json(r), "data", [])):
                if type(d) != "dict" or dget(d, "adopted", True) == False:
                    continue
                mac = as_text(dget(d, "mac")).lower()
                item = by_mac.get(mac)
                if item == None:
                    item = {"name": as_text(dget(d, "name")) or as_text(dget(d, "model")) or "Device", "pending": False, "known": False, "version": ""}
                    items.append(item)
                    if mac != "":
                        by_mac[mac] = item
                flag = d.get("upgradable")
                if flag == True or flag == False:
                    item["known"] = True
                    item["pending"] = item["pending"] or flag == True
                if item["pending"]:
                    item["version"] = clean_version(dget(d, "upgrade_to_firmware")) or clean_version(dget(d, "latest_available_firmware"))

        r = api_get(origin + CLASSIC_PATH + site_ref + "/stat/sysinfo", key, 300)
        if r.status_code == 200:
            syslist = as_list(dget(resp_json(r), "data", []))
            if len(syslist) > 0:
                info = syslist[0]
                flag = dget(info, "update_available")
                downloaded = dget(info, "update_downloaded")
                if flag == True or flag == False or downloaded == True:
                    network_known = True
                    items.append({
                        "name": "Network",
                        "pending": flag == True or downloaded == True,
                        "known": True,
                        "version": clean_version(dget(info, "update_version")) or clean_version(dget(info, "latest_version")),
                    })

    return {"items": items, "network_known": network_known}

def updates_frames(data, config, key, n):
    th = data_theme(data)
    L = th["labels"]
    LIME = th["colors"]["LIME"]
    YELLOW = th["colors"]["YELLOW"]
    ORANGE = th["colors"]["ORANGE"]
    WHITE = th["colors"]["WHITE"]
    info = fetch_updates(data, key, config.bool("use_classic", True))
    items = info["items"]
    pending = [i for i in items if i["pending"]]
    unknown = [i for i in items if not i["known"]]
    frames = []
    if len(pending) == 0:
        if len(items) == 0:
            lines = [(L["no_update"], WHITE), (L["update_detail"], ORANGE)]
        elif len(unknown) > 0 or not info["network_known"]:
            if len(unknown) == len(items):
                lines = [(L["no_update"], WHITE), (L["update_detail"], ORANGE)]
            else:
                lines = [("Partial info", WHITE), ("Check console", ORANGE)]
        else:
            lines = [(L["updated1"], WHITE), (L["updated2"], LIME)]
        kids = [render.Box(height = 4)]
        for line, color in lines:
            kids.append(txt(line, color))
            kids.append(render.Box(height = 2))
        for f in range(n):
            ok_updates = len(items) > 0 and len(unknown) == 0 and info["network_known"]
            frames.append(screen(L["updates"], LIME if ok_updates else ORANGE, render.Column(cross_align = "center", children = kids), f, 1, th = th))
        return frames

    pages = []
    if len(pending) <= 3:
        pages.append(pending)
    else:
        for start in range(0, len(pending), 3):
            pages.append(pending[start:start + 3])
    for f in range(n):
        page = 0
        if len(pages) > 1:
            page = min(len(pages) - 1, f * len(pages) // n)
        kids = []
        for item in pages[page]:
            name = pretty_name(item["name"])
            version = item["version"]
            if version == "":
                version = "New"
            kids.append(row64(name, version, WHITE, ORANGE, height = 8))
        title = L["updates_pending"]
        if len(pages) > 1:
            # Page indicator replaces part of the title only when needed.
            title = L["updates"] + " %d/%d" % (page + 1, len(pages))
        frames.append(screen(title, YELLOW, render.Padding(pad = (0, 1, 0, 0), child = render.Column(children = kids)), f, 1, ORANGE, th = th))
    return frames

def camera_pick(cams, want):
    want = want.strip().lower()
    if want == "":
        for c in cams:
            if dget(c, "state") == "CONNECTED":
                return c
        return cams[0] if len(cams) > 0 else None
    for c in cams:
        if as_text(dget(c, "id")).lower() == want:
            return c
    for c in cams:
        if want in as_text(dget(c, "name")).lower():
            return c
    return None

CAM_EVENT_ICONS = {
    "person": [".#.", "###", ".#.", ".#.", "#.#"],
    "vehicle": [".....", ".###.", "#####", "#####", ".#.#."],
    "animal": ["#...#", ".#.#.", "..#..", ".###.", ".###."],
    "package": ["#####", "##.##", "#####", "#...#", "#####"],
    "motion": ["..#..", ".#.#.", "#...#", ".#.#.", "..#.."],
}

def camera_events(origin, key, camera_id):
    cache_key = "unifi_ult_cam_events_" + hash.md5(origin + "/" + camera_id)[:10]
    unavailable = cache.get(cache_key + "_unavailable")
    if unavailable == "1":
        return None
    query = "limit=50&orderDirection=DESC&types=smartDetectZone&types=motion&types=smartDetectLine"
    if camera_id != "":
        query += "&cameras=" + camera_id
    urls = [
        origin + PROTECT_PATH + "/events?" + query,
        origin + "/proxy/protect/api/events?" + query,
    ]
    for url in urls:
        r = http.get(url, headers = {"X-API-KEY": key, "Accept": "application/json"}, ttl_seconds = 30)
        if r.status_code == 200:
            body = resp_json(r)
            if type(body) == "list":
                return body
            rows = dget(body, "data")
            if type(rows) == "list":
                return rows
    cache.set(cache_key + "_unavailable", "1", ttl_seconds = 120)
    return None

def camera_event_kind(e):
    types = as_list(dget(e, "smartDetectTypes", []))
    for kind in ["person", "vehicle", "animal", "package"]:
        if kind in types:
            return kind
    if "face" in types:
        return "person"
    if "licensePlate" in types:
        return "vehicle"
    if dget(e, "type") == "motion":
        return "motion"
    return ""

def valid_person_name(v):
    name = as_text(v)
    if name.strip() == "":
        return ""
    if name.strip().lower() in ["unknown", "unknown person", "unknown face", "unrecognized", "none"]:
        return ""
    return name

def event_person(e):
    meta = dget(e, "metadata", {})
    for thumb in as_list(dget(meta, "detectedThumbnails", [])):
        if dget(thumb, "type") != "face":
            continue
        candidates = [
            dget(thumb, "name"),
            dget(dget(thumb, "group", {}), "name"),
            dget(dget(thumb, "attributes", {}), "matchedName"),
        ]
        for candidate in candidates:
            name = valid_person_name(candidate)
            if name != "":
                return name
    return ""

def event_age(age):
    age = max(0, int(age))
    if age < 60:
        return "%ds" % age
    if age < 3600:
        return "%dm" % (age // 60)
    if age < 86400:
        return "%dh" % (age // 3600)
    return "%dd" % (age // 86400)

def camera_image(url, key):
    r = http.get(url, headers = {"X-API-KEY": key}, ttl_seconds = TTL_SNAP)
    if r.status_code == 200:
        body = r.body()
        if len(body) >= 100:
            return body
    return None

def camera_frames(data, config, key, n):
    th = data_theme(data)
    c = th["colors"]
    L = th["labels"]
    origin = data["origin"]
    resp = api_get(origin + PROTECT_PATH + "/cameras", key, TTL_SITES)
    if resp.status_code != 200:
        return []
    body = resp_json(resp)
    cams = body if type(body) == "list" else as_list(dget(body, "data", []))
    cams = [c for c in cams if type(c) == "dict"]
    want = (config.str("camera") or "").strip()
    cam = camera_pick(cams, want)
    if cam == None:
        return []

    mode = config.str("camera_events") or "auto"
    show_events = mode == "on" or (mode == "auto" and want != "")
    event = None
    event_status = ""
    if show_events:
        camera_id = as_text(dget(cam, "id")) if want != "" else ""
        events = camera_events(origin, key, camera_id)
        if events == None:
            event_status = L["cam_events_unavailable"]
        else:
            latest = -1
            for e in events:
                if type(e) != "dict" or camera_event_kind(e) == "":
                    continue
                ec = as_text(dget(e, "camera")) or as_text(dget(e, "device"))
                if camera_id != "" and ec != camera_id:
                    continue
                start = as_num(dget(e, "start"))
                if start == None:
                    continue
                if start < 100000000000:
                    start = start * 1000
                if start > latest:
                    latest = start
                    event = e
            if event == None:
                event_status = L["cam_no_events"]

    if event != None:
        ec = as_text(dget(event, "camera")) or as_text(dget(event, "device"))
        for candidate in cams:
            if as_text(dget(candidate, "id")) == ec:
                cam = candidate
                break

    img = None
    if event != None:
        eid = as_text(dget(event, "id"))
        if eid != "":
            img = camera_image(origin + "/proxy/protect/api/events/" + eid + "/thumbnail", key)
    if img == None:
        img = camera_image(origin + PROTECT_PATH + "/cameras/" + as_text(dget(cam, "id")) + "/snapshot", key)

    cam_name = as_text(dget(cam, "name")) or L["camera"]
    top = fit(cam_name, 62)
    line1 = ""
    line2 = ""
    kind = ""
    age = 0
    if event != None:
        kind = camera_event_kind(event)
        line1 = L["cam_" + kind]
        if kind == "person":
            person = event_person(event)
            if person != "":
                line1 = person
        start = as_num(dget(event, "start"))
        if start < 100000000000:
            start = start * 1000
        age = max(0, time.now().unix - int(start // 1000))
        if age > 1800:
            line2 = L["cam_last_seen"] + " " + event_age(age) + L["cam_ago_old"]
        else:
            line2 = event_age(age) + " ago"
    elif show_events:
        line2 = event_status

    frames = []
    for f in range(n):
        kids = [render.Box(width = 64, height = 32, color = "#000000")]
        if img != None:
            kids.append(render.Image(src = img, width = 64, height = 32))

        if not show_events:
            captions = [L["cam_cap1"], L["cam_cap2"], L["cam_cap3"]]
            cap = captions[(f // 10) % len(captions)]
            if th["sparkles"] != "full" and th["sparkles"] != "light":
                cap = fit(cam_name, 62)
            if th["confetti"]:
                scan_y = (f * 2) % 34
                kids.append(place(0, scan_y, render.Box(width = 64, height = 1, color = "#FFFFFF22")))
            kids.append(place(0, 25, render.Box(width = 64, height = 7, color = "#000000AA", child = render.Row(expanded = True, main_align = "center", cross_align = "center", children = [txt(cap, c["PINK"])]))))
        else:
            # Minimal text, no bars: one short shadowed line so the photo stays visible.
            label = top
            if event != None:
                label = line1 + " " + event_age(age)
            elif label == "":
                label = line2
            label = fit(label, 62)
            tc = c["PINK"] if th["sparkles"] == "full" else WHITE
            kids.append(place(2, 26, txt(label, "#000000")))
            kids.append(place(1, 25, txt(label, tc)))
            if img == None:
                kids.append(place(1, 10, txt(fit(L["cam_snap"], 62), c["ORANGE"])))
        if th["sparkles"] == "full":
            kids.append(sparkles(f, 2, th["sparks"]))
        frames.append(render.Stack(children = kids))
    return frames

# ---------------------------------------------------------------- topology

def topo_icon(rows, color):
    return render.Column(children = [
        render.Row(children = [
            render.Box(width = 1, height = 1, color = color if ch == "#" else "#000000")
            for ch in row.elems()
        ])
        for row in rows
    ])

TOPO_ICONS = {
    "wan": ["..###..", ".#.#.#.", "#######", ".#.#.#.", "..###.."],
    "gateway": ["...#...", ".#####.", "#.....#", "#######", ".#...#."],
    "switch": [".......", "#######", "#.#.#.#", "#######", "......."],
    "ap": ["#.....#", ".#####.", "...#...", "..###..", ".#####."],
}

def topo_count(v):
    if v == None:
        return "-"
    if v > 99:
        return "99+"
    return "%d" % int(v)

def topology_nodes(data, key, use_classic):
    devices = data.get("devices", [])
    if len(devices) == 0:
        return None
    classic = {}
    if use_classic:
        r = api_get(data["origin"] + CLASSIC_PATH + data["site_ref"] + "/stat/device", key, 300)
        if r.status_code == 200:
            for d in as_list(dget(resp_json(r), "data", [])):
                if type(d) == "dict":
                    mac = as_text(dget(d, "mac")).lower()
                    if mac != "":
                        classic[mac] = d

    by_id = {}
    for d in devices:
        ident = as_text(dget(d, "id"))
        if ident != "":
            by_id[ident] = as_text(dget(d, "macAddress")).lower()

    counts = {}
    have_counts = False
    clients = data.get("clients", [])
    if len(clients) > 0:
        have_counts = True
        for item in clients:
            mac = by_id.get(as_text(dget(item, "uplinkDeviceId")), "")
            if mac == "":
                have_counts = False
                break
            counts[mac] = counts.get(mac, 0) + 1
    if not have_counts:
        counts = {}
        sta = data.get("top")
        if sta != None:
            have_counts = True
            for item in as_list(sta):
                mac = as_text(dget(item, "sw_mac")) if dget(item, "is_wired", False) == True else as_text(dget(item, "ap_mac"))
                mac = mac.lower()
                if mac == "":
                    have_counts = False
                    break
                counts[mac] = counts.get(mac, 0) + 1

    nodes = {}
    order = []
    for i, d in enumerate(devices):
        mac = as_text(dget(d, "macAddress")).lower()
        ident = mac or ("device%d" % i)
        cd = classic.get(mac, {})
        up = dget(cd, "uplink", {})
        parent = as_text(dget(up, "uplink_mac")).lower()
        if parent == "":
            parent = as_text(dget(cd, "last_uplink_mac")).lower()
        if parent == "":
            parent_id = as_text(dget(d, "uplinkDeviceId"))
            if parent_id == "":
                parent_id = as_text(dget(dget(d, "uplink", {}), "deviceId"))
            parent = by_id.get(parent_id, "")

        # Newer integration-only consoles expose uplinks on the device detail endpoint.
        if parent == "" and not classic and not is_gateway(d) and d != data.get("gateway") and i <= 8:
            did = as_text(dget(d, "id"))
            site_id = data.get("site_id", "")
            if did != "" and site_id != "":
                r = api_get(data["origin"] + LOCAL_PATH + "/sites/" + site_id + "/devices/" + did, key, 300)
                if r.status_code == 200:
                    detail = resp_json(r)
                    parent = by_id.get(as_text(dget(dget(detail, "uplink", {}), "deviceId")), "")

        typ = as_text(dget(cd, "type")).lower()
        features = as_list(dget(d, "features", []))
        if d == data.get("gateway"):
            kind = "gateway"
        elif typ == "uap" or "accessPoint" in features:
            kind = "ap"
        elif typ == "usw" or "switching" in features:
            kind = "switch"
        else:
            kind = "switch"
        count = as_num(dget(cd, "num_sta"))
        if have_counts:
            count = counts.get(mac, 0)
        nodes[ident] = {
            "id": ident,
            "name": as_text(dget(d, "name")) or as_text(dget(cd, "name")) or as_text(dget(d, "model")) or data_theme(data)["labels"]["topo_device"],
            "parent": parent,
            "kind": kind,
            "online": dget(d, "state") == "ONLINE",
            "count": count,
        }
        order.append(ident)

    root = None
    for i, d in enumerate(devices):
        if d == data.get("gateway"):
            root = order[i]
            break
    if root == None:
        root = order[0]

    children = {ident: [] for ident in order}
    for ident in order:
        if ident == root:
            continue
        parent = nodes[ident]["parent"]
        if parent not in nodes or parent == ident:
            parent = root
        children[parent].append(ident)
    for ident in order:
        children[ident] = sorted(children[ident], key = lambda x: (0 if nodes[x]["kind"] == "switch" else 1, nodes[x]["name"].lower(), x))

    # Walk the tree, attaching otherwise unreachable devices (invalid cycles) to the root.
    flat = []
    levels = {root: 0}
    parents = {}
    queue = [root]
    for step in range(len(order)):
        if step >= len(queue):
            for ident in order:
                if ident not in levels:
                    queue.append(ident)
                    levels[ident] = 1
                    parents[ident] = root
                    flat.append(ident)
                    break
        if step >= len(queue):
            break
        cur = queue[step]
        for child in children[cur]:
            if child not in levels:
                levels[child] = levels[cur] + 1
                parents[child] = cur
                queue.append(child)
                flat.append(child)
    return {"nodes": nodes, "root": root, "flat": flat, "levels": levels, "parents": parents}

def topo_center(kids, x, y, content, width):
    left = max(0, min(64 - width, x - width // 2))
    kids.append(place(left, y, content))

def topo_hline(kids, x1, x2, y, color):
    a = min(x1, x2)
    kids.append(place(a, y, render.Box(width = abs(x2 - x1) + 1, height = 1, color = color)))

def topo_vline(kids, x, y1, y2, color):
    a = min(y1, y2)
    kids.append(place(x, a, render.Box(width = 1, height = abs(y2 - y1) + 1, color = color)))

def topo_client_color(item, classic, wired, c):
    if wired:
        return (c["topo_wired"], 0)
    status = -1
    score = as_num(dget(classic, "satisfaction", dget(item, "satisfaction")))
    if score != None and score >= 0 and score <= 100:
        status = 4 if score < 50 else (3 if score < 70 else 1)
    signal = as_num(dget(classic, "signal", dget(item, "signal")))
    if signal != None and signal < 0:
        sig = 4 if signal <= -80 else (3 if signal <= -70 else 1)
        status = max(status, sig)
    if status == 4:
        return (c["RED"], 4)
    if status == 3:
        return (c["YELLOW"], 3)
    if status == 1:
        return (c["LIME"], 1)
    return (c["gray"], 2)

def topo_clients(data, topo):
    nodes = topo["nodes"]
    c = data_theme(data)["colors"]
    by_id = {}
    for i, d in enumerate(data.get("devices", [])):
        ident = as_text(dget(d, "id"))
        mac = as_text(dget(d, "macAddress")).lower()
        if ident != "":
            by_id[ident] = mac or ("device%d" % i)

    integrated = [x for x in as_list(data.get("clients")) if type(x) == "dict"]
    classic = [x for x in as_list(data.get("top")) if type(x) == "dict"]
    classic_by_mac = {}
    for x in classic:
        mac = as_text(dget(x, "mac")).lower()
        if mac != "":
            classic_by_mac[mac] = x
    integrated_by_mac = {}
    for x in integrated:
        mac = as_text(dget(x, "macAddress")).lower()
        if mac != "":
            integrated_by_mac[mac] = x

    # The integration client list is limited to one page; classic data may
    # contain the remaining clients on larger networks.
    primary = integrated
    use_classic_primary = False
    if len(integrated) == 0 or (data.get("total", len(integrated)) > len(integrated) and len(classic) > len(integrated)):
        if len(classic) > 0:
            primary = classic
            use_classic_primary = True

    groups = {ident: [] for ident in nodes}
    unknown = "__unknown__"
    groups[unknown] = []
    for entry in primary:
        if use_classic_primary:
            cl = entry
            item = integrated_by_mac.get(as_text(dget(cl, "mac")).lower(), {})
        else:
            item = entry
            cl = classic_by_mac.get(as_text(dget(item, "macAddress")).lower(), {})

        typ = as_text(dget(item, "type")).upper()
        wired = typ == "WIRED" or (typ == "" and dget(cl, "is_wired", False) == True)
        parent = by_id.get(as_text(dget(item, "uplinkDeviceId")), "")
        if parent not in nodes:
            parent = ""
        if parent == "":
            candidates = []
            if wired:
                candidates.extend([dget(cl, "sw_mac"), dget(item, "sw_mac")])
            else:
                candidates.extend([dget(cl, "ap_mac"), dget(item, "ap_mac")])
            for obj in [item, cl]:
                candidates.extend([dget(obj, "uplink_mac"), dget(obj, "uplinkMac")])
                up = dget(obj, "uplink", {})
                candidates.extend([dget(up, "uplink_mac"), dget(up, "mac"), by_id.get(as_text(dget(up, "deviceId")), "")])

            # Wired clients plugged directly into a gateway often have no switch MAC.
            if wired:
                candidates.append(dget(cl, "gw_mac"))
            candidates.extend([dget(cl, "ap_mac") if wired else None])
            for candidate in candidates:
                mac = as_text(candidate).lower()
                if mac != "" and mac in nodes:
                    parent = mac
                    break
        if parent == "":
            if len(nodes) == 1:
                parent = topo["root"]
            else:
                parent = unknown
        groups[parent].append(topo_client_color(item, cl, wired, c))

    for ident in list(groups.keys()):
        groups[ident] = sorted(groups[ident], key = lambda x: x[1])

    if len(primary) > 0:
        for ident in nodes:
            nodes[ident]["count"] = len(groups[ident])
    if len(groups[unknown]) > 0:
        nodes[unknown] = {
            "id": unknown,
            "name": data_theme(data)["labels"]["topo_other"],
            "parent": "",
            "kind": "unknown",
            "online": True,
            "count": len(groups[unknown]),
        }
    return groups

def topo_label_count(v):
    if v == None:
        return "-"
    if v >= 10000:
        return "%dk" % int(v // 1000)
    return "%d" % int(v)

def topo_dim(color):
    out = "#"
    for i in [1, 3, 5]:
        v = int(color[i:i + 2], 16) // 2
        hexdigits = "0123456789abcdef"
        out += hexdigits[v // 16] + hexdigits[v % 16]
    return out

TOPO_MINI = {
    "switch": ["...", "###", "#.#", "###", "..."],
    "ap": ["#.#", ".#.", ".#.", "###", "###"],
    "unknown": ["##.", "..#", ".#.", "...", ".#."],
}

def topo_panel_label(kids, d, x, y, w, th, compact = False):
    c = th["colors"]
    count = topo_label_count(d["count"])
    cw = width_px(count)
    color = c["LIME"] if d["online"] else c["RED"]
    if compact and (d["kind"] == "switch" or d["kind"] == "ap"):
        icon = TOPO_MINI[d["kind"]]
        iw = 3
    elif d["kind"] == "unknown":
        icon = TOPO_MINI["unknown"]
        iw = 3
        color = c["gray"]
    else:
        icon = TOPO_ICONS[d["kind"]]
        iw = 7
    kids.append(place(x, y, topo_icon(icon, color)))
    name_x = x + iw + 1
    available = x + w - cw - 2 - name_x
    name = d["name"]
    if width_px(name) > available and compact:
        chars = max(0, (available + 1) // 4)
        name = "".join([ch for ch in name.codepoints()][:chars]).rstrip()
    elif width_px(name) > available:
        name = fit(name, max(0, available))
    kids.append(place(name_x, y, txt(name, WHITE if d["online"] else c["RED"])))
    kids.append(place(x + w - cw, y, txt(count, WHITE)))

def topo_needed(count, w, dx = 2, dy = 2):
    if count <= 0:
        return 0
    cols = max(1, (w + dx - 1) // dx)
    rows = (count + cols - 1) // cols
    return (rows - 1) * dy + 1

def topo_dots(items, x, y, w, h, center = None):
    count = len(items)
    if count == 0 or w <= 0 or h <= 0:
        return []

    max_cols = max(1, (w + 1) // 2)
    max_rows = max(1, (h + 1) // 2)
    shown = items
    dense = False
    if count > max_cols * max_rows:
        # Large clusters: combine clients into separated dots, retaining the
        # worst Wi-Fi status. The device label still shows the actual count.
        capacity = max_cols * max_rows
        shown = []
        for j in range(capacity):
            a = j * count // capacity
            b = (j + 1) * count // capacity
            worst = items[a]
            for k in range(a + 1, b):
                if items[k][1] > worst[1]:
                    worst = items[k]
            shown.append(worst)

    total = len(shown)
    if total <= 6:
        rows = 1
    elif dense:
        rows = (total + max_cols - 1) // max_cols
    else:
        if h >= 10:
            rows = (h - 1) // 3 + 1
        else:
            rows = (h - 1) // 2 + 1
        rows = min(rows, max(1, (total + 3) // 4))
        rows = max(rows, (total + max_cols - 1) // max_cols)

    cols = max(1, min(max_cols, (total + rows - 1) // rows))
    rows = (total + cols - 1) // cols
    dx = 2
    dy = 1 if dense else 2
    if cols > 1:
        dx = max(2, min(3 if total <= 6 or total > 100 else 4, (w - 1) // (cols - 1)))
    if rows > 1 and not dense:
        dy = max(2, min(3, (h - 1) // (rows - 1)))

    cluster_w = (cols - 1) * dx + 1
    cluster_h = (rows - 1) * dy + 1
    left = x + (w - cluster_w) // 2
    if center != None:
        left = center - cluster_w // 2
    left = max(x, min(x + w - cluster_w, left))

    # Center larger clusters vertically within the space assigned to the device.
    top = y
    if h - cluster_h > 2:
        top = y + (h - cluster_h) // 2
    out = []
    for i, item in enumerate(shown):
        row = i // cols
        col = i % cols
        in_row = min(cols, total - row * cols)
        row_left = left + ((cols - in_row) * dx) // 2
        out.append((row_left + col * dx, top + row * dy, item[0]))
    return out

def topo_pages(topo, groups):
    ids = list(topo["flat"])
    if len(groups.get("__unknown__", [])) > 0:
        ids.append("__unknown__")
    if len(ids) == 0:
        return [[]]

    # Full-width rows keep device names readable. Very large device lists use
    # two columns to avoid an excessive number of pages.
    per = 2 if len(ids) <= 10 else 4
    pages_n = (len(ids) + per - 1) // per
    pages = []
    start = 0
    for p in range(pages_n):
        size = len(ids) // pages_n + (1 if p < len(ids) % pages_n else 0)
        pages.append(ids[start:start + size])
        start += size
    return pages

def topo_weight(count):
    if count <= 0:
        return 0
    if count <= 6:
        return 1
    if count <= 20:
        return 2
    if count <= 50:
        return 3
    if count <= 100:
        return 4
    return 5

def topology_frames(data, key, use_classic, n):
    topo = topology_nodes(data, key, use_classic)
    if topo == None:
        return []
    th = data_theme(data)
    c = th["colors"]
    L = th["labels"]
    groups = topo_clients(data, topo)
    nodes = topo["nodes"]
    root = topo["root"]
    pages = topo_pages(topo, groups)

    wan = classic_sub(data, "wan")
    www = classic_sub(data, "www")
    internet_ok = dget(www, "status") == "ok" or (www == None and nodes[root]["online"])
    if www == None and wan != None:
        internet_ok = as_text(dget(wan, "status")) not in ("error", "down", "critical")

    rendered = []
    line_col = c["topo_line"]
    for pi, ids in enumerate(pages):
        kids = [render.Box(width = 64, height = 32, color = "#000000")]
        rows = [[(root, 0, 64)]]
        if len(ids) >= 3:
            for j in range(0, len(ids), 2):
                pair = ids[j:j + 2]
                if len(pair) == 2:
                    rows.append([(pair[0], 0, 31), (pair[1], 33, 31)])
                else:
                    rows.append([(pair[0], 0, 64)])
        else:
            for ident in ids:
                rows.append([(ident, 0, 64)])

        heights = []
        active = []
        counts = []
        limits = []
        for r, row in enumerate(rows):
            count = max([len(groups[p[0]]) for p in row])
            counts.append(count)
            active.append(count > 0)
            heights.append(1 if count > 0 else 0)
            limit = 0
            if count > 0:
                limit = 32
                if count <= 6:
                    limit = 1
                elif count <= 12:
                    limit = 3
                elif count <= 24:
                    limit = 5
                if r == 0 and len(rows) > 1:
                    # Keep the gateway compact unless it has many of its own clients.
                    root_need = topo_needed(count, 62, 3, 2)
                    if count > 60:
                        root_need = max(root_need, 7)
                    limit = min(32, max(1, root_need, min(limit, 5) if count > 30 else 1))
            limits.append(limit)

        separator = 2
        used = len(rows) * 5 + (len(rows) - 1) * separator
        for r in range(len(rows)):
            if active[r]:
                used += 2
        minimum_total = used
        if minimum_total > 29 and separator == 2:
            separator = 1
            used -= len(rows) - 1
        remaining = max(0, 32 - used)

        # Preserve two pixels between sections; this also leaves room for connectors.
        for _ in range(32):
            if remaining <= 0:
                break
            best = -1
            best_score = -1
            for r in range(len(rows)):
                minimum = max([topo_needed(len(groups[p[0]]), p[2] - 2, 2, 2) for p in rows[r]])
                if heights[r] < minimum:
                    score = minimum - heights[r]
                    if score > best_score:
                        best = r
                        best_score = score
            if best < 0:
                break
            heights[best] += 1
            remaining -= 1

        for _ in range(32):
            if remaining <= 0:
                break
            best = -1
            best_score = -1.0
            for r in range(len(rows)):
                if active[r] and heights[r] < limits[r]:
                    score = float(topo_weight(counts[r])) / float(heights[r] + 1)
                    if score > best_score:
                        best = r
                        best_score = score
            if best < 0:
                break
            heights[best] += 1
            remaining -= 1

        # Spread unused vertical space between device sections.
        gaps = [separator for _ in rows]
        if len(rows) > 1:
            for j in range(remaining):
                idx = 1 + j % (len(rows) - 1)
                if gaps[idx] < 4:
                    gaps[idx] += 1

        dots = []
        y = 0
        for r, row in enumerate(rows):
            if r > 0:
                y += gaps[r]

            for ident, x, w in row:
                d = nodes[ident]
                center = None
                if ident == root:
                    kids.append(place(1, y, topo_icon(TOPO_ICONS["wan"], c["CYAN"] if internet_ok else c["RED"])))
                    kids.append(place(10, y, txt(L["topo_wan"], c["gray"] if th["sparkles"] != "full" else c["PINK"])))
                    gw_x = 29
                    topo_hline(kids, 22, gw_x - 1, y + 2, line_col)
                    kids.append(place(gw_x, y, topo_icon(TOPO_ICONS["gateway"], c["LIME"] if d["online"] else c["RED"])))
                    count = topo_label_count(d["count"])
                    kids.append(place(gw_x + 9, y, txt(count, WHITE)))
                    name_x = gw_x + 9 + width_px(count) + 3
                    if len(pages) > 1:
                        indicator = "%d/%d" % (pi + 1, len(pages))
                        kids.append(place(63 - width_px(indicator), y, txt(indicator, c["YELLOW"])))
                    elif width_px(d["name"]) <= 63 - name_x:
                        kids.append(place(63 - width_px(d["name"]), y, txt(d["name"], c["DIM"])))
                    if len(groups[root]) <= 12:
                        center = gw_x + 3
                else:
                    topo_panel_label(kids, d, x + 1, y, w - 2, th, compact = w < 64)
                dots.extend(topo_dots(groups[ident], x + 1, y + 6, w - 2, heights[r], center))

            if len(row) == 2:
                topo_vline(kids, 32, y, min(31, y + 4 + heights[r]), line_col)
            y += 5 + ((1 + heights[r]) if active[r] else 0)

        if len(ids) == 0 and len(groups[root]) == 0:
            msg = L["topo_none"]
            topo_center(kids, 32, 19, txt(msg, c["DIM"]), width_px(msg))
        rendered.append((kids, dots))

    # Multi-page networks get a little more time so each page stays readable.
    total_frames = n
    if len(pages) > 1:
        total_frames = max(n, min(len(pages) * 10, max(n, 50)))

    frames = []
    memo = {}
    mode = th["sparkles"]
    dim_cache = {}
    for f in range(total_frames):
        pi = min(len(rendered) - 1, f * len(rendered) // total_frames)

        # Determine the frame offset within this page.
        start = (pi * total_frames + len(rendered) - 1) // len(rendered)
        end = ((pi + 1) * total_frames + len(rendered) - 1) // len(rendered)
        local = f - start
        length = max(1, end - start)
        kids, dots = rendered[pi]
        visible = len(dots)
        twinkles = []
        if mode != "none" and len(dots) > 0:
            reveal = max(1, min(4, length // 3))
            if local < reveal:
                visible = max(1, len(dots) * (local + 1) // (reveal + 1))
            else:
                phase = (local - reveal) // 2
                number = 2 if mode == "light" else 5
                for j in range(min(number, len(dots))):
                    twinkles.append((phase * 17 + j * 29 + pi * 7) % len(dots))

        fk = (pi, visible, tuple(twinkles))
        if fk not in memo:
            layer = list(kids)
            for i in range(visible):
                x, y, color = dots[i]
                col = color
                if i in twinkles:
                    if mode == "full":
                        col = WHITE
                    else:
                        if color not in dim_cache:
                            dim_cache[color] = topo_dim(color)
                        col = dim_cache[color]
                if 0 <= x and x < 64 and 0 <= y and y < 32:
                    layer.append(place(x, y, px(col)))
            memo[fk] = render.Stack(children = layer)
        frames.append(memo[fk])
    return frames

# ---------------------------------------------------------------- speed test replay

ST_DIGITS = {"0": ["###", "#.#", "#.#", "#.#", "###"], "1": [".#.", "##.", ".#.", ".#.", "###"], "2": ["##.", "..#", ".#.", "#..", "###"], "3": ["##.", "..#", ".#.", "..#", "##."], "4": ["#.#", "#.#", "###", "..#", "..#"], "5": ["###", "#..", "##.", "..#", "##."], "6": [".##", "#..", "###", "#.#", "###"], "7": ["###", "..#", ".#.", ".#.", ".#."], "8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "##."], ".": [".", ".", ".", ".", "#"], "-": ["...", "...", "###", "...", "..."]}

ST_GAUGE = [
    (25, 7, 1, 13),
    (26, 7, 3, 14),
    (29, 7, 3, 15),
    (32, 7, 3, 16),
    (35, 7, 3, 17),
    (38, 7, 1, 18),
    (21, 8, 2, 12),
    (23, 8, 3, 13),
    (26, 8, 3, 14),
    (29, 8, 3, 15),
    (32, 8, 3, 16),
    (35, 8, 3, 17),
    (38, 8, 3, 18),
    (41, 8, 2, 19),
    (18, 9, 3, 11),
    (21, 9, 3, 12),
    (24, 9, 2, 13),
    (38, 9, 2, 18),
    (40, 9, 3, 19),
    (43, 9, 3, 20),
    (16, 10, 2, 10),
    (18, 10, 3, 11),
    (21, 10, 1, 12),
    (42, 10, 1, 19),
    (43, 10, 3, 20),
    (46, 10, 2, 21),
    (14, 11, 2, 9),
    (16, 11, 3, 10),
    (45, 11, 3, 21),
    (48, 11, 2, 22),
    (12, 12, 1, 8),
    (13, 12, 3, 9),
    (48, 12, 3, 22),
    (51, 12, 1, 23),
    (11, 13, 3, 8),
    (14, 13, 1, 9),
    (49, 13, 1, 22),
    (50, 13, 3, 23),
    (9, 14, 2, 7),
    (11, 14, 2, 8),
    (51, 14, 2, 23),
    (53, 14, 2, 24),
    (8, 15, 4, 7),
    (52, 15, 4, 24),
    (7, 16, 3, 6),
    (54, 16, 3, 25),
    (6, 17, 1, 5),
    (7, 17, 2, 6),
    (55, 17, 2, 25),
    (57, 17, 1, 26),
    (6, 18, 2, 5),
    (56, 18, 2, 26),
    (5, 19, 3, 5),
    (56, 19, 3, 26),
    (4, 20, 3, 4),
    (57, 20, 3, 27),
    (4, 21, 2, 4),
    (58, 21, 2, 27),
    (3, 22, 3, 3),
    (58, 22, 3, 28),
    (3, 23, 2, 3),
    (59, 23, 2, 28),
    (2, 24, 3, 2),
    (59, 24, 3, 29),
    (2, 25, 2, 2),
    (60, 25, 2, 29),
    (2, 26, 2, 1),
    (60, 26, 2, 30),
    (2, 27, 2, 1),
    (60, 27, 2, 30),
    (1, 28, 3, 0),
    (60, 28, 3, 31),
    (1, 29, 3, 0),
    (60, 29, 3, 31),
    (1, 30, 3, 0),
    (60, 30, 3, 31),
]

def st_center(kids, y, content, width, left = 0, span = 64):
    kids.append(place(left + max(0, (span - width) // 2), y, content))

def st_text(kids, y, text, color, left = 0, span = 64):
    st_center(kids, y, txt(text, color), width_px(text), left, span)

def st_number(v):
    if v == None:
        return "--"
    return hour_number(v)

def st_ping(v):
    if v == None:
        return "--"
    if v < 10 and int(v) != v:
        return hour_number(v)
    return "%d" % int(v + 0.5)

def st_big_width(s):
    w = 0
    for ch in s.elems():
        glyph = ST_DIGITS.get(ch)
        if glyph == None:
            return 100
        w += len(glyph[0]) * 2 + 2
    return max(0, w - 2)

def st_big(kids, y, s, color, left = 0, span = 64, max_width = 46):
    w = st_big_width(s)
    if w > max_width:
        st_text(kids, y + 3, s, color, left, span)
        return
    x = left + max(0, (span - w) // 2)
    for ch in s.elems():
        glyph = ST_DIGITS[ch]
        for row in range(5):
            line = glyph[row]
            for start in range(len(line)):
                if line[start] == "#" and (start == 0 or line[start - 1] != "#"):
                    n = 1
                    for end in range(start + 1, len(line)):
                        if line[end] == "#" and n == end - start:
                            n += 1
                    kids.append(place(x + start * 2, y + row * 2, render.Box(width = n * 2, height = 2, color = color)))
        x += len(glyph[0]) * 2 + 2

def st_timestamp(v):
    t = as_num(v)
    if t == None or t <= 0:
        return 0
    if t < 100000000000:
        return int(t * 1000)
    return int(t)

def st_valid(v):
    n = as_num(v)
    if n == None or n < 0:
        return None
    return n

def latest_speed_test(data, key, use_classic):
    if not use_classic:
        return None
    r = api_get(data["origin"] + "/proxy/network/v2/api/site/" + data["site_ref"] + "/aggregated-dashboard", key, 120, {"historySeconds": "3600"})
    best = None
    if r.status_code == 200:
        rows = as_list(dget(dget(resp_json(r), "speed_test"), "data", []))
        for row in rows:
            if type(row) != "dict":
                continue
            down = st_valid(dget(row, "download_mbps"))
            up = st_valid(dget(row, "upload_mbps"))
            if down == None and up == None:
                continue
            t = st_timestamp(dget(row, "time"))
            wan = as_text(dget(row, "wan_networkgroup")) or as_text(dget(row, "interface_name"))
            if best == None or t > best["time"]:
                best = {"down": down, "up": up, "ping": st_valid(dget(row, "latency_ms")), "time": t, "wan": wan}
    if best != None:
        return best

    # Older firmware reports the last test in stat/health, under wan or www.
    health = as_list(data.get("classic"))
    ordered = [classic_sub(data, "wan"), classic_sub(data, "www")]
    for sub in health:
        if dget(sub, "subsystem") not in ["wan", "www"]:
            ordered.append(sub)
    for sub in ordered:
        if type(sub) != "dict":
            continue
        status = as_text(dget(sub, "speedtest_status", "")).lower()
        if status in ["error", "failed", "failure"]:
            continue
        down = st_valid(dget(sub, "xput_down"))
        up = st_valid(dget(sub, "xput_up"))
        t = st_timestamp(dget(sub, "speedtest_lastrun"))
        if (down == None and up == None) or (t == 0 and not down and not up):
            continue
        return {"down": down, "up": up, "ping": st_valid(dget(sub, "speedtest_ping")), "time": t, "wan": ""}
    return None

def st_noise(seed, i, salt):
    v = (seed + (i + 1) * 374761 + (salt + 1) * 668265) % 2147483647
    v = (v * 48271 + 1) % 2147483647
    v = (v * 48271 + 1) % 2147483647
    v = (v * 48271 + 1) % 2147483647
    return float(v % 20001) / 10000.0 - 1.0

def st_animated(final, t, seed, salt, style):
    if t >= 0.84:
        return final
    if t <= 0:
        return 0.0
    ramp = min(1.0, t / 0.55)
    progress = 1.0 - (1.0 - ramp) * (1.0 - ramp) * (1.0 - ramp)
    position = t * 19.0
    i = int(position)
    frac = ease(position - i)
    noise = st_noise(seed, i, salt) * (1.0 - frac) + st_noise(seed, i + 1, salt) * frac
    amplitude = 0.045 if style == "smooth" else 0.085
    value = progress + noise * amplitude * min(1.0, t / 0.15)
    if style != "smooth":
        # Damped overshoot gives the livelier themes a little bounce.
        u = max(0.0, (t - 0.40) / 0.44)
        if u > 0:
            wave = 4.0 * u * (1.0 - u)
            if u < 0.5:
                value += 0.12 * wave
            else:
                value -= 0.05 * wave
    if t > 0.64:
        settle = ease((t - 0.64) / 0.20)
        value = value * (1.0 - settle) + settle
    return max(0.0, final * value)

def st_gauge(ratio, color, edge, track):
    kids = []
    filled = int(max(0.0, min(1.0, ratio)) * 32 + 0.5)
    for x, y, w, segment in ST_GAUGE:
        col = track
        if segment < filled:
            col = edge if segment == filled - 1 else color
        kids.append(place(x, y, render.Box(width = w, height = 1, color = col)))
    return kids

def speedtest_frames(data, key, use_classic, delay = 200):
    test = latest_speed_test(data, key, use_classic)
    if test == None:
        return []
    th = data_theme(data)
    c = th["colors"]
    L = th["labels"]
    style = th["speedtest_motion"]
    count = (15000 + delay // 2) // delay
    seed_text = str(test["time"]) + "/" + str(test["down"] or 0) + "/" + str(test["up"] or 0)
    seed = 17
    for ch in seed_text.elems():
        seed = (seed * 31 + ord(ch)) % 2147483647

    phases = []
    if test["ping"] != None:
        phases.append(("ping", 2.5))
    if test["down"] != None:
        phases.append(("down", 4.5))
    if test["up"] != None:
        phases.append(("up", 4.5))
    active = count - (3500 // delay)
    total_weight = 0.0
    for phase, weight in phases:
        total_weight += weight

    timeline = []
    acc = 0.0
    for i, entry in enumerate(phases):
        phase, weight = entry
        begin = int(active * acc / total_weight + 0.5)
        acc += weight
        end = active if i == len(phases) - 1 else int(active * acc / total_weight + 0.5)
        for f in range(begin, end):
            timeline.append((phase, float(f - begin) / max(1, end - begin - 1)))
    for f in range(count - len(timeline)):
        timeline.append(("result", 1.0))

    if test["time"] > 0:
        age = max(0, time.now().unix - test["time"] // 1000)
        if age < 60:
            ran = L["st_now"]
        else:
            ran = L["st_ran"] + event_age(age) + L["st_ago"]
    else:
        ran = L["st_unknown_time"]

    maximum = max(test["down"] or 0, test["up"] or 0, 1)
    scale = 1000.0
    for candidate in [10, 25, 50, 100, 250, 500, 1000, 2500, 5000, 10000, 25000, 100000]:
        if maximum * 1.05 <= candidate:
            scale = float(candidate)
            break
    if maximum * 1.05 > 100000:
        scale = float(maximum) * 1.25

    speedtest_track = c.get("traffic_grid", "#303030") if th["sparkles"] == "none" else "#303030"
    result = [render.Box(width = 64, height = 32, color = "#000000")]
    st_text(result, 1, "DOWN", c["down"], 0, 32)
    st_text(result, 1, "UP", c["up"], 32, 32)
    st_big(result, 8, st_number(test["down"]), WHITE, 0, 31, 30)
    st_big(result, 8, st_number(test["up"]), WHITE, 33, 31, 30)
    result.append(place(32, 2, render.Box(width = 1, height = 16, color = speedtest_track)))
    result.append(place(2, 19, render.Box(width = 60, height = 1, color = speedtest_track)))

    ping_label = "PING " + st_ping(test["ping"]) + (" ms" if test["ping"] != None else "")
    wan = test["wan"]
    if wan != "" and width_px(ping_label) + width_px(wan) + 6 <= 64:
        result.append(place(1, 21, txt(ping_label, c["LIME"])))
        result.append(place(63 - width_px(wan), 21, txt(wan, c["gray"])))
    else:
        st_text(result, 21, fit(ping_label, 62), c["LIME"])

    # The final comment is shown briefly before the result age.
    frames = []
    memo = {}
    gauge_memo = {}
    result_index = 0
    for f, entry in enumerate(timeline):
        phase, t = entry
        if phase == "result":
            comment = result_index < (1000 // delay) and L["st_done"] != ""
            rk = ("result", comment)
            if rk not in memo:
                kids = list(result)
                bottom = L["st_done"] if comment else ran
                st_text(kids, 27, fit(bottom, 62), c["YELLOW"] if comment else c["gray"])
                memo[rk] = render.Stack(children = kids)
            frames.append(memo[rk])
            result_index += 1
            continue

        if phase == "ping":
            pulse = (f * delay // 400) % 3
            pk = ("ping", pulse)
            if pk not in memo:
                kids = [render.Box(width = 64, height = 32, color = "#000000")]
                title = L["st_ping_title"]
                st_text(kids, 0, title, c["LIME"])
                st_big(kids, 11, st_ping(test["ping"]), WHITE)
                st_text(kids, 24, "ms", c["gray"])
                for j in range(3):
                    h = 5 + j * 5
                    col = c["LIME"] if j <= pulse else speedtest_track
                    kids.append(place(10 - j * 4, 18 - h // 2, render.Box(width = 1, height = h, color = col)))
                    kids.append(place(53 + j * 4, 18 - h // 2, render.Box(width = 1, height = h, color = col)))
                memo[pk] = render.Stack(children = kids)
            frames.append(memo[pk])
            continue

        final = test[phase]
        salt = 1 if phase == "down" else 2
        value = st_animated(final, t, seed, salt, style)
        color = c[phase]
        edge = c[phase + "_edge"]
        title = L["st_" + phase]
        if style != "smooth" and t >= 0.30 and t < 0.84:
            title = L["st_" + phase + "_comment"]
        bounce = 1 if style != "smooth" and t > 0.42 and t < 0.60 else 0
        number = st_number(value)
        filled = int(max(0.0, min(1.0, value / scale)) * 32 + 0.5)
        fk = (phase, number, filled, title, bounce)
        if fk not in memo:
            gk = (phase, filled)
            if gk not in gauge_memo:
                gauge_memo[gk] = st_gauge(value / scale, color, edge, speedtest_track)
            kids = [render.Box(width = 64, height = 32, color = "#000000")] + gauge_memo[gk]
            kids.append(place(1, 0, direction_arrow(phase == "up", color)))
            st_text(kids, 0, title, color)
            st_big(kids, 13 - bounce, number, WHITE, max_width = 42)
            st_text(kids, 26, "Mbps", c["gray"])
            memo[fk] = render.Stack(children = kids)
        frames.append(memo[fk])
    return frames

def rotation_groups(screens, budget):
    # Partition long rotations into balanced groups without cutting animations.
    costs = [len(sc) + 4 for sc in screens]
    total = 0
    for cost in costs:
        total += cost
    if budget <= 0 or total <= budget or len(screens) <= 1:
        return [screens]

    def partition(limit):
        groups = []
        current = []
        used = 0
        for i, sc in enumerate(screens):
            if len(current) > 0 and used + costs[i] > limit:
                groups.append(current)
                current = []
                used = 0
            current.append(sc)
            used += costs[i]
        if len(current) > 0:
            groups.append(current)
        return groups

    best = partition(budget)
    target = len(best)
    lo = max(costs)
    hi = budget
    for _ in range(12):
        if lo < hi:
            mid = (lo + hi) // 2
            candidate = partition(mid)
            if len(candidate) <= target:
                hi = mid
            else:
                lo = mid + 1
    return partition(hi)

# ---------------------------------------------------------------- transitions

def transition(prev_last, next_first, kind, th = None):
    """Flashy transition frames between two screens."""
    if th == None:
        th = THEMES["professional"]
    SPARK_COLORS = th["sparks"]
    if th["transitions"] == "slide":
        kind = 0
    out = []
    steps = 4
    for i in range(1, steps + 1):
        p = i * 64 // steps
        if kind == 0:
            # slide left
            fr = render.Stack(children = [
                render.Padding(pad = (-p, 0, 0, 0), child = prev_last),
                render.Padding(pad = (64 - p, 0, 0, 0), child = next_first),
                confetti(i, 8, colors = SPARK_COLORS) if th["confetti"] else render.Box(width = 1, height = 1),
            ])
        elif kind == 1:
            # sparkle wipe: a glitter column sweeps across, revealing the next
            fr = render.Stack(children = [
                prev_last,
                render.Padding(pad = (0, 0, 0, 0), child = render.Box(width = p, height = 32, child = next_first)),
                render.Padding(pad = (max(p - 2, 0), 0, 0, 0), child = render.Column(children = [
                    px(SPARK_COLORS[(i + j) % len(SPARK_COLORS)])
                    for j in range(32)
                ])),
                confetti(i + 3, 10, colors = SPARK_COLORS) if th["confetti"] else render.Box(width = 1, height = 1),
            ])
        else:
            # vertical slide up
            q = i * 32 // steps
            fr = render.Stack(children = [
                render.Padding(pad = (0, -q, 0, 0), child = prev_last),
                render.Padding(pad = (0, 32 - q, 0, 0), child = next_first),
                sparkles(i, 4, SPARK_COLORS),
            ])
        out.append(fr)
    return out

def main(config):
    th = get_theme(config)
    L = th["labels"]
    YELLOW = th["colors"]["YELLOW"]
    RED = th["colors"]["RED"]
    key = (config.str("api_key") or "").strip()
    if key == "":
        return card(L["no_key"], YELLOW, L["enter_key"], th = th)
    if not key_ok(key):
        return card(L["bad_key"], RED, L["invalid_key_detail"], th = th)

    data, err = fetch_all(config, key)
    if err != None:
        return err

    data["theme"] = th
    delay = SPEEDS.get(config.str("cycle_speed") or "normal", 200)
    screens = []
    hold = HOLD_FRAMES
    if config.bool("show_clients", True):
        screens.append(clients_frames(data, hold))
    if config.bool("show_top", True):
        screens.append(top_frames(data, hold))
    if config.bool("show_speed", True):
        screens.append(speed_frames(data, delay))
    if config.bool("show_history", config.bool("show_speed", True)):
        screens.append(history_frames(data, key, config.bool("use_classic", True), hold))
    if config.bool("show_speedtest", True):
        speedtest = speedtest_frames(data, key, config.bool("use_classic", True), delay)
        if len(speedtest) > 0:
            screens.append(speedtest)
    if config.bool("show_weak", True):
        weak = weakest_frames(data, hold)
        if len(weak) > 0:
            screens.append(weak)
    if config.bool("show_wan", True):
        screens.append(wan_frames(data, hold))
    if config.bool("show_devices", True):
        screens.append(devices_frames(data, hold))
    if config.bool("show_topology", True):
        topology = topology_frames(data, key, config.bool("use_classic", True), hold)
        if len(topology) > 0:
            screens.append(topology)
    if config.bool("show_ap", True):
        screens.append(ap_frames(data, key, hold))
    if config.bool("show_updates", True):
        screens.append(updates_frames(data, config, key, hold))
    configured_camera = (config.str("camera") or "").strip() != ""
    camera_mode = config.str("camera_events") or "auto"
    if config.bool("show_camera", False) or (configured_camera and camera_mode == "auto") or camera_mode == "on":
        camera = camera_frames(data, config, key, hold)
        if len(camera) > 0:
            screens.append(camera)
    if len(screens) == 0:
        screens.append(clients_frames(data, hold))

    limit = config.str("rotation_limit") or "60"
    limit_seconds = int(limit) if limit in ["45", "60", "90", "120"] else 0
    groups = rotation_groups(screens, limit_seconds * 1000 // delay)
    if len(groups) > 1:
        rotation_key = "unifi_ult_rotation_" + hash.md5(data["host"])[:10]
        saved = as_text(cache.get(rotation_key))
        index = int(saved) if saved.isdigit() else time.now().unix // 60
        index = index % len(groups)
        screens = groups[index]
        cache.set(rotation_key, str((index + 1) % len(groups)), ttl_seconds = 86400)

    frames = []
    for i, s in enumerate(screens):
        if i > 0 and len(screens) > 1:
            frames.extend(transition(screens[i - 1][-1], s[0], (i - 1) % 3, th))
        frames.extend(s)
    if len(screens) > 1:
        frames.extend(transition(screens[-1][-1], screens[0][0], len(screens) % 3, th))
    return render.Root(delay = delay, show_full_animation = True, child = render.Animation(children = frames))

def toggle(id, name, default):
    return schema.Toggle(id = id, name = name, desc = "Show this screen.", icon = "star", default = default)

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Text(
                id = "host",
                name = "Console address",
                desc = "Hostname of your UniFi console with a certificate the display trusts, e.g. unifi.example.com. A bare IP cannot present a trusted certificate.",
                icon = "server",
            ),
            schema.Text(
                id = "api_key",
                name = "API key",
                desc = "A Network API key from your console: Settings > Control Plane > Integrations.",
                icon = "key",
                secret = True,
            ),
            toggle("show_clients", "Clients", True),
            toggle("show_top", "Top clients", True),
            toggle("show_speed", "Live traffic gauges", True),
            toggle("show_history", "Traffic history (last hour)", True),
            schema.Toggle(
                id = "show_speedtest",
                name = "Speed test replay",
                desc = "Show a stylized 15-second replay of the router's last speed test. Skipped when no result is available.",
                icon = "gauge",
                default = True,
            ),
            toggle("show_weak", "Weakest Wi-Fi clients", True),
            toggle("show_wan", "WAN status", True),
            toggle("show_devices", "Network devices", True),
            toggle("show_topology", "Network topology", True),
            toggle("show_ap", "Top clients: 24h + live", True),
            toggle("show_updates", "Pending updates", True),
            toggle("show_camera", "Camera (Protect)", False),
            schema.Text(
                id = "camera",
                name = "Camera",
                desc = "Optional. Part of a Protect camera name, or its ID. Setting a camera enables its event screen by default.",
                icon = "camera",
            ),
            schema.Dropdown(
                id = "camera_events",
                name = "Camera events",
                desc = "Show the latest Protect detection. Auto enables the camera screen and events when a camera is set. Requires an API account that can read Protect event history; otherwise the live snapshot is shown.",
                icon = "video",
                default = "auto",
                options = [
                    schema.Option(display = "Auto (when camera is set)", value = "auto"),
                    schema.Option(display = "On (all cameras if none set)", value = "on"),
                    schema.Option(display = "Off (live snapshot)", value = "off"),
                ],
            ),
            schema.Toggle(
                id = "use_classic",
                name = "Classic API extras",
                desc = "Also read the classic API for top-client traffic, WAN IP, ISP and latency. Turn off if your display cannot reach it; the app falls back gracefully.",
                icon = "database",
                default = True,
            ),
            schema.Dropdown(
                id = "theme",
                name = "Theme",
                desc = "Sets the colors, labels and animation style.",
                icon = "palette",
                default = "professional",
                options = [
                    schema.Option(display = "Professional", value = "professional"),
                    schema.Option(display = "Playful", value = "playful"),
                    schema.Option(display = "Extra", value = "extra"),
                ],
            ),
            schema.Dropdown(
                id = "rotation_limit",
                name = "Maximum rotation length",
                desc = "Longer rotations are split into groups and continue on the next refresh. Each screen can also be turned off individually.",
                icon = "clock",
                default = "60",
                options = [
                    schema.Option(display = "45 seconds", value = "45"),
                    schema.Option(display = "60 seconds", value = "60"),
                    schema.Option(display = "90 seconds", value = "90"),
                    schema.Option(display = "120 seconds", value = "120"),
                    schema.Option(display = "Unlimited", value = "0"),
                ],
            ),
            schema.Dropdown(
                id = "cycle_speed",
                name = "Cycle speed",
                desc = "How long each screen stays visible. The live traffic gauges always last about 15 seconds.",
                icon = "gauge",
                default = "normal",
                options = [
                    schema.Option(display = "Chill (8 s per screen)", value = "chill"),
                    schema.Option(display = "Normal (5 s per screen)", value = "normal"),
                    schema.Option(display = "Fast (3 s per screen)", value = "fast"),
                ],
            ),
        ],
    )

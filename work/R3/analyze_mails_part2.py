import json, os, re, socket, urllib.request, urllib.error, html, sys

BASE = "/srv/qubes-lab/runs/completion-20261212/R3"
ARCH = f"{BASE}/mail-archives"

def http_get(url, t=10):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (X11; Linux x86_64; rv:128.0) Gecko/20100101 Firefox/128.0"})
    with urllib.request.urlopen(req, timeout=t) as r:
        return r.status, r.read().decode("utf-8", "replace")

# 1. Check win-pv-devel msg00075.html Follow-Ups and grub-gnu-2026-12 thread children
st, m75 = http_get("https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00075.html")
open(f"{ARCH}/win-pv-devel-msg00075.html", "w").write(m75)
m_fu = re.search(r'Follow-Ups?:.*?(?:</ul>|<hr)', m75, re.S | re.I)
print("win-pv-devel msg00075 Follow-Ups:", html.unescape(re.sub(r'<[^>]+>', ' ', m_fu.group(0))).strip() if m_fu else "NONE", flush=True)

# Check latest 6 messages in win-pv-devel Dec 2026
win_txt = open(f"{ARCH}/win-pv-devel-2026-12.dat", encoding="utf-8", errors="replace").read()
win_msgs = sorted(set(re.findall(r'msg\d+\.html', win_txt)))
print("win-pv-devel Dec 2026 highest msg:", win_msgs[-6:], flush=True)

# Check grub-gnu msg00015.html Follow-Ups
st_g, mg15 = http_get("https://lists.gnu.org/archive/html/grub-devel/2026-12/msg00015.html")
open(f"{ARCH}/grub-gnu-msg00015.html", "w").write(mg15)
g_fu = re.search(r'Follow-Ups?:.*?(?:</ul>|<hr)', mg15, re.S | re.I)
print("grub-gnu msg00015 Follow-Ups:", html.unescape(re.sub(r'<[^>]+>', ' ', g_fu.group(0))).strip() if g_fu else "NONE", flush=True)

# Check FDO grub-devel new.atom
_, fdo_atom = http_get("https://lore.freedesktop.org/grub-devel/new.atom")
open(f"{ARCH}/grub-fdo-new.atom", "w").write(fdo_atom)
titles = re.findall(r'<title>(.*?)</title>', fdo_atom)
authors = re.findall(r'<name>(.*?)</name>', fdo_atom)
print("FDO grub-devel new.atom latest 10:", flush=True)
for t, a in list(zip(titles[1:], authors))[:10]:
    print(f"  {html.unescape(a)} | {html.unescape(t)}", flush=True)

# 2. Check Codeberg waterfish/allinone open issue & ayakael.net forge
for label, url in [
    ("waterfish/allinone issues", "https://codeberg.org/api/v1/repos/waterfish/allinone/issues?state=all"),
    ("ayakael qports", "https://ayakael.net/api/v1/repos/forge/qports"),
    ("ayakael qports issues", "https://ayakael.net/api/v1/repos/forge/qports/issues?state=all"),
    ("ayakael qports commits", "https://ayakael.net/api/v1/repos/forge/qports/commits?sha=r4.3&limit=5"),
    ("ayakael builder issues", "https://ayakael.net/api/v1/repos/forge/qubes-builder-alpine/issues?state=all"),
    ("ayakael builder commits", "https://ayakael.net/api/v1/repos/forge/qubes-builder-alpine/commits?limit=5"),
]:
    try:
        st, body = http_get(url, t=8)
        data = json.loads(body)
        print(f"=== {label} ({st}) ===", flush=True)
        if isinstance(data, list):
            for it in data[:5]:
                if "commit" in it:
                    print(f"  commit {it.get('sha','')[:10]} | {it['commit'].get('committer',{}).get('date')} | {it['commit'].get('message','').splitlines()[0]}", flush=True)
                else:
                    print(f"  #{it.get('number')} ({it.get('state')}) {it.get('title')} by {it.get('user',{}).get('login')} updated={it.get('updated_at')}", flush=True)
        else:
            print(" ", data.get("full_name"), "updated=", data.get("updated_at"), "open_issues=", data.get("open_issues_count"), flush=True)
    except Exception as e:
        print(f"=== {label} ERROR: {repr(e)} ===", flush=True)

# 3. NNTP sweep on nntp.lore.kernel.org:119 (fast pipelined STAT + bounded OVER)
ALL_OUR_MSGIDS = [
    "179697601127.1478221.11641778781224378619@proton.me",
    "179697602708.1478284.7239849330416841768@proton.me",
    "179697602708.1478284.8174483922264450108@proton.me",
    "179697602708.1478284.2095028812104724264@proton.me",
    "179698119360.1607380.484291333233126350@proton.me",
    "179698241464.1622666.104092949738764528@proton.me",
    "179709123459.3605882.12490489379420868693@proton.me",
    "179709124982.3606079.13368049057778547303@proton.me",
    "179710951130.3730541.16511326580612760178@proton.me",
    "179710958040.3731173.1329525945302665159@proton.me",
    "179710976338.3732406.5946460840315570186@proton.me",
    "179710989817.3733247.18008165618947494723@proton.me",
    "179710996930.3733725.12311529091625463099@proton.me",
    "179711007295.3734553.2199098032049235609@proton.me",
    "179711021235.3735659.5086459426218107048@proton.me",
    "179711021235.3735659.13639715847617383918@proton.me",
    "179702178325.2144882.12541772547559263173@proton.me",
    "179702178326.2144882.7624358141648509609@proton.me",
    "179702178326.2144882.7518484581531716783@proton.me",
    "179702178326.2144882.2991073342265574680@proton.me",
    "179702178326.2144882.5048274601340289637@proton.me",
    "179705376184.2692759.3157093445238577862@proton.me",
    "179705376184.2692759.13853311659728962796@proton.me",
    "179705376184.2692759.18314132770948104007@proton.me",
    "179705376184.2692759.1152091524370514308@proton.me",
    "179705376185.2692759.6061876429070642471@proton.me",
    "179707125195.2941208.7396187423049414477@proton.me",
    "179702185684.2145175.6463388890604751600@proton.me",
    "179702185684.2145175.8736203703555524123@proton.me",
    "179702185684.2145175.13195335692769596181@proton.me",
    "179702565712.2219494.5777281738138446436@proton.me",
    "179702565712.2219494.13828434294026473802@proton.me",
    "179705559329.2698305.13793904024539925263@proton.me",
    "179709153031.3608826.8683214719522128383@proton.me",
    "179709153031.3608826.18347299251790263926@proton.me",
    "179709153031.3608826.1499759960238440153@proton.me",
    "179709156683.3609145.14175158136253596696@proton.me",
    "179702194587.2145632.16535361742872397876@proton.me",
    "179702196653.2145731.1021571642061709653@proton.me",
    "179706351617.2832488.1531453003000128130@proton.me",
    "179702198104.2145776.11015581065963018861@proton.me",
    "179702199546.2145845.9867698282935870140@proton.me",
    "179702201014.2145917.10148309666026579964@proton.me",
    "179706349954.2832371.18017839594614428137@proton.me",
    "179702202398.2145993.3535202037793104587@proton.me",
    "179702203767.2146074.10639093054612052308@proton.me",
    "179702205200.2146249.12105238401246341791@proton.me",
    "179706350778.2832444.2870362529386535794@proton.me",
    "179702206591.2146451.14048442832911466255@proton.me",
    "179706346248.2832069.3370258683460011985@proton.me",
    "179707316281.3086952.18110411252814334992@proton.me",
]

print("\n=== NNTP nntp.lore.kernel.org:119 SWEEP ===", flush=True)
with socket.create_connection(("nntp.lore.kernel.org", 119), timeout=15) as s:
    s.settimeout(15)
    f = s.makefile("rwb")
    print("Banner:", f.readline().decode("utf-8", "replace").strip(), flush=True)

    # Pipeline STATs!
    for mid in ALL_OUR_MSGIDS:
        f.write(f"STAT <{mid}>\r\n".encode())
    f.flush()
    stat_results = {}
    for mid in ALL_OUR_MSGIDS:
        resp = f.readline().decode("utf-8", "replace").strip()
        stat_results[mid] = resp.startswith("223")

    found_cnt = sum(1 for v in stat_results.values() if v)
    print(f"STAT our Message-IDs on lore NNTP: {found_cnt}/{len(ALL_OUR_MSGIDS)} present", flush=True)
    for mid, ok in stat_results.items():
        if not ok:
            print(f"  MISSING on lore NNTP: <{mid}>", flush=True)

    def nntp_cmd(cmd_str):
        f.write((cmd_str + "\r\n").encode())
        f.flush()
        return f.readline().decode("utf-8", "replace").strip()

    def nntp_multiline(cmd_str):
        resp = nntp_cmd(cmd_str)
        lines = []
        if resp.startswith(("215", "220", "221", "222", "224")):
            while True:
                ln = f.readline().decode("utf-8", "replace").rstrip("\r\n")
                if ln == ".":
                    break
                if ln.startswith(".."):
                    ln = ln[1:]
                lines.append(ln)
        return resp, lines

    GROUPS = [
        ("org.kernel.vger.linux-usb", 300),
        ("org.kernel.vger.linux-block", 350),
        ("org.xen.lists.xen-devel", 500),
        ("org.kernel.vger.netdev", 800),
        ("org.kernel.x86", 200),
    ]
    nntp_replies = []
    for grp, window in GROUPS:
        gr = nntp_cmd(f"GROUP {grp}")
        print(f"\nGROUP {grp} -> {gr}", flush=True)
        if not gr.startswith("211"):
            continue
        parts = gr.split()
        low, high = int(parts[2]), int(parts[3])
        start = max(low, high - window)
        resp, rows = nntp_multiline(f"XOVER {start}-{high}")
        print(f"  Scanned {len(rows)} XOVER rows ({start}..{high})", flush=True)
        our_mids_in_grp = set()
        for _ in range(3):
            for row in rows:
                cols = row.split("\t")
                if len(cols) < 6:
                    continue
                anum, subj, frm, dt, mid, refs = cols[:6]
                mid_bare = mid.strip("<>")
                if ("faycalbaklouti" in frm.lower() or "uugzozefng" in frm.lower()
                    or mid_bare in stat_results):
                    our_mids_in_grp.add(mid_bare)
                elif any(om in refs for om in our_mids_in_grp) or any(om in refs for om in ALL_OUR_MSGIDS):
                    our_mids_in_grp.add(mid_bare)
        for row in rows:
            cols = row.split("\t")
            if len(cols) < 6:
                continue
            anum, subj, frm, dt, mid, refs = cols[:6]
            mid_bare = mid.strip("<>")
            is_ours = "faycalbaklouti" in frm.lower() or "uugzozefng" in frm.lower()
            in_our_thread = mid_bare in our_mids_in_grp or any(om in refs for om in our_mids_in_grp)
            if in_our_thread:
                tag = "OURS" if is_ours else "REPLY"
                print(f"  [{tag}] #{anum} | {dt} | {frm} | {subj} | {mid}", flush=True)
                if not is_ours:
                    ar_resp, ar_lines = nntp_multiline(f"ARTICLE {anum}")
                    art_text = "\n".join(ar_lines)
                    safe_id = re.sub(r'[^A-Za-z0-9._@-]', '_', mid_bare)
                    open(f"{ARCH}/nntp-{grp}-{anum}-{safe_id}.eml", "w").write(art_text)
                    nntp_replies.append({
                        "group": grp,
                        "num": anum,
                        "subject": subj,
                        "from": frm,
                        "date": dt,
                        "msgid": mid,
                        "refs": refs,
                        "preview": "\n".join(ar_lines[:100])[:3000],
                    })
    nntp_cmd("QUIT")

open(f"{BASE}/nntp-replies.json", "w").write(json.dumps({
    "stat_results": stat_results,
    "replies": nntp_replies,
}, indent=2))
print(f"\nSaved {len(nntp_replies)} NNTP reply records to {BASE}/nntp-replies.json", flush=True)


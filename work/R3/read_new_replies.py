import json, glob, socket

BASE = "/srv/qubes-lab/runs/completion-20261212/R3"
ARCH = f"{BASE}/mail-archives"

data = json.load(open(f"{BASE}/nntp-replies.json"))
for r in data["replies"]:
    if r["group"] == "org.kernel.vger.linux-usb" and int(r["num"]) >= 139538:
        print("=" * 72)
        print(f"GROUP={r['group']} NUM={r['num']} DATE={r['date']}")
        print(f"FROM={r['from']}")
        print(f"SUBJECT={r['subject']}")
        print(f"MSGID={r['msgid']}")
        matches = glob.glob(f"{ARCH}/nntp-{r['group']}-{r['num']}-*.eml")
        if matches:
            txt = open(matches[0]).read()
            # split headers and body
            parts = txt.split("\n\n", 1)
            body = parts[1] if len(parts) > 1 else txt
            print("--- BODY ---")
            print(body[:4000])

# Also check LIST ACTIVE on nntp.lore.kernel.org for xen and linux-kernel / netdev latest
with socket.create_connection(("nntp.lore.kernel.org", 119), timeout=15) as s:
    s.settimeout(15)
    f = s.makefile("rwb")
    f.readline()
    def cmd_multi(c):
        f.write((c + "\r\n").encode()); f.flush()
        resp = f.readline().decode("utf-8", "replace").strip()
        out = []
        if resp.startswith(("215", "224")):
            while True:
                ln = f.readline().decode("utf-8", "replace").rstrip("\r\n")
                if ln == ".": break
                out.append(ln)
        return resp, out
    _, active = cmd_multi("LIST ACTIVE")
    matched_grps = [g.split()[0] for g in active if any(k in g for k in ["xen", "grub", "x86", "usb", "netdev", "block"])]
    print("\n=== MATCHED NNTP GROUPS ON LORE ===")
    for g in matched_grps:
        print(" ", g)

    # Scan org.xenproject.lists.xen-devel (or whatever xen group matched) and check LKML around our gntalloc/discontig/privcmd msgids!
    for g in [x for x in matched_grps if "xen" in x or "grub" in x]:
        f.write(f"GROUP {g}\r\n".encode()); f.flush()
        gr = f.readline().decode("utf-8", "replace").strip()
        print(f"\nGROUP {g} -> {gr}")
        if gr.startswith("211"):
            low, high = int(gr.split()[2]), int(gr.split()[3])
            st = max(low, high - 400)
            _, rows = cmd_multi(f"XOVER {st}-{high}")
            for row in rows:
                cols = row.split("\t")
                if len(cols) >= 6:
                    anum, subj, frm, dt, mid, refs = cols[:6]
                    if "faycal" in frm.lower() or "uugzozefng" in frm.lower() or "@proton.me" in refs:
                        tag = "OURS" if ("faycal" in frm.lower() or "uugzozefng" in frm.lower()) else "REPLY"
                        if tag == "REPLY":
                            print(f"  [{tag}] #{anum} | {dt} | {frm} | {subj} | {mid}")

    # For LKML (org.kernel.vger.linux-kernel), find article numbers of our 4 LKML patches via STAT/HEAD Xref!
    LKML_MIDS = [
        "179709123459.3605882.12490489379420868693@proton.me", # gntalloc
        "179709124982.3606079.13368049057778547303@proton.me", # x86-discontig
        "179710951130.3730541.16511326580612760178@proton.me", # privcmd-mremap
        "179710958040.3731173.1329525945302665159@proton.me",  # privcmd-mmap-resource
    ]
    lkml_nums = []
    for mid in LKML_MIDS:
        f.write(f"HEAD <{mid}>\r\n".encode()); f.flush()
        hr = f.readline().decode("utf-8", "replace").strip()
        hdrs = []
        if hr.startswith("221"):
            while True:
                ln = f.readline().decode("utf-8", "replace").rstrip("\r\n")
                if ln == ".": break
                hdrs.append(ln)
        for h in hdrs:
            if h.lower().startswith("xref:"):
                print(f"  HEAD <{mid}> -> {h}")
                for tok in h.split():
                    if tok.startswith("org.kernel.vger.linux-kernel:"):
                        lkml_nums.append(int(tok.split(":")[1]))
    if lkml_nums:
        f.write(b"GROUP org.kernel.vger.linux-kernel\r\n"); f.flush()
        gr = f.readline().decode("utf-8", "replace").strip()
        high = int(gr.split()[3])
        st = min(lkml_nums)
        print(f"\nScanning LKML XOVER {st}..{high} ({high - st + 1} rows) for replies to our 4 LKML patches...")
        _, rows = cmd_multi(f"XOVER {st}-{high}")
        for row in rows:
            cols = row.split("\t")
            if len(cols) >= 6:
                anum, subj, frm, dt, mid, refs = cols[:6]
                if any(m in refs for m in LKML_MIDS) or ("faycal" in frm.lower() or "uugzozefng" in frm.lower()):
                    tag = "OURS" if ("faycal" in frm.lower() or "uugzozefng" in frm.lower()) else "REPLY"
                    print(f"  LKML [{tag}] #{anum} | {dt} | {frm} | {subj} | {mid}")
    f.write(b"QUIT\r\n"); f.flush()


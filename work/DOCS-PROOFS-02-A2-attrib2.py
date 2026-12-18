
import json
A = "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB"
d = json.load(open(A + "/attribution-v1.json"))
att = d["attribution"]
print(type(att), len(att))
want = ["qubes-builder-rpm#161","qubes-issues#1962","qubes-app-linux-usb-proxy#66","qubes-issues#11339","qubes-issues#11120","qubes-builderv2#274","qubes-issues#10313","qubes-issues#10960","qubes-app-linux-usb-proxy#65","qubes-app-linux-split-ssh#3","qubes-issues#11396"]
items = att if isinstance(att, list) else list(att.values())
for it in items:
    name = it.get("item","")
    if any(name.endswith(w) for w in want):
        st = it.get("steps", {})
        print("==", name, "|", it.get("title"))
        for k in ("finding","verification","patch","review","text"):
            for e in st.get(k, [])[:4]:
                print("   ", k, "|", e.get("model"), "|", e.get("share"), "|", e.get("session_or_lane"), "|", (e.get("basis") or "")[:160])


import json, re, os
A = "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB"
d = json.load(open(A + "/attribution-v1.json"))
print(type(d), (list(d.keys())[:20] if isinstance(d, dict) else len(d)))
folders = """QubesOS__qubes-app-linux-split-ssh__agent-filter QubesOS__qubes-app-linux-usb-proxy__65-rerun-l4 QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339 QubesOS__qubes-app-linux-usb-proxy__usb-import-port-lock-11120 QubesOS__qubes-builder-gentoo__15 QubesOS__qubes-builder-rpm__161 QubesOS__qubes-builderv2__272 QubesOS__qubes-builderv2__273 QubesOS__qubes-builderv2__copy-out-isolation QubesOS__qubes-builderv2__host-git-config QubesOS__qubes-builderv2__publish-state-fixes QubesOS__qubes-core-admin-addon-whonix__32 QubesOS__qubes-core-admin-client__10313-events-runtime-cache QubesOS__qubes-core-admin-client__10960-lightdm-audio QubesOS__qubes-core-admin-client__540 QubesOS__qubes-core-admin-client__541 QubesOS__qubes-core-admin-client__542 QubesOS__qubes-core-admin-client__543 QubesOS__qubes-core-admin-client__544 QubesOS__qubes-core-admin-client__545-truncated-chunks""".split()
s = json.dumps(d)
for f in folders:
    hits = [m.start() for m in re.finditer(re.escape(f) + r'(?![\w-])', s)]
    print("==", f, len(hits))
    for h in hits[:3]:
        print("   ", s[max(0, h-420):h+120].replace("\\n", " "))

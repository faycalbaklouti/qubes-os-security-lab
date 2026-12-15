#!/bin/bash
# drop2-03-source-check.sh CLONE WORKDIR
#
# CLONE is a git clone of Nio692001/qubes-bsd-guests with the tags openbsd-drop1 and openbsd-drop2.
# WORKDIR is the directory drop2-01-fetch-and-extract.sh filled (root/ and body.txt). Prints what the
# drop 2 source changed in the files the drop 1 findings were about, fetches the release notes and the
# repository file the project's site serves, and compares the agent package of the drop 2 source with
# the drop 2 image. It writes one file, WORKDIR/release-openbsd-drop2.json.
set -u
CLONE=${1:?usage: $0 CLONE WORKDIR}
WORK=${2:?usage: $0 CLONE WORKDIR}
ROOT=$WORK/root
BODY=$WORK/body.txt
AGENT=openbsd/agent/qubes-vm-agent/files
D1=openbsd-drop1
D2=openbsd-drop2

say() { printf '\n### %s\n' "$*"; }
run() { printf '$ %s\n' "$*"; "$@" 2>&1; echo "[rc=$?]"; }
changed_lines() { printf '$ git diff -U0 %s %s -- %s | grep -E "^[-+][^-+]"\n' "$D1" "$D2" "$1"; git diff -U0 "$D1" "$D2" -- "$1" | grep -E '^[-+][^-+]'; echo "[rc=$?]"; }

cd "$CLONE" || exit 1

say "tags, and the commits between them"
run git rev-parse "$D1" "$D2"
run git log --format='%h %ad %s' --date=iso "$D1..$D2"
run git diff --shortstat "$D1" "$D2"

say "finding 1: syspatch in the image build recipe, and the kernel series"
for tag in "$D1" "$D2"; do
	printf '$ git show %s:openbsd/template/mkimg-tmplx-openbsd-rel.sh | grep -c syspatch\n' "$tag"
	git show "$tag:openbsd/template/mkimg-tmplx-openbsd-rel.sh" | grep -c syspatch
done
run git grep -n -E 'kernel \(bsd.xen|^Built:' "$D2" -- openbsd/kernel-patches/SERIES

say "finding 1: the update scripts the workaround uses, every changed line between the tags"
for f in usr/local/libexec/qubes/qubes-update-env etc/qubes-rpc/qubes.InstallUpdatesGUI usr/local/libexec/qubes/qubes-update-run usr/local/libexec/qubes/vmupdate-python3; do
	changed_lines "$AGENT/$f"
done

say "finding 2: the update check condition at drop 2, and every changed line of the two scripts"
run git grep -n 'qubes-service/qubes-update-check' "$D2" -- "$AGENT/etc/rc.d/qubes_update_check" "$AGENT/usr/local/libexec/qubes/qubes-late-start"
changed_lines "$AGENT/etc/rc.d/qubes_update_check"
changed_lines "$AGENT/usr/local/libexec/qubes/qubes-late-start"

say "finding 5: the default for user calls through doas at drop 2"
run git grep -n -E 'ON by default|0:1\|2:\*|0:0\)' "$D2" -- "$AGENT/usr/local/libexec/qubes/qubes-user-calls-setup"

say "finding 6: the net qube role at drop 2 (feature request, documents, the firewall agent's header)"
run git grep -n 'qubes-firewall=' "$D2" -- "$AGENT/etc/qubes/post-install.d/10-qubes-agent-features.sh"
run git grep -n -i -E 'network qube role|netvm role|qvm-firewall enforcement' "$D2" -- docs/PARITY.md docs/TESTER-GUIDE.md README.md
printf '$ git show %s:%s/usr/local/lib/qubes-agent/qubes-firewall-pf | sed -n 1,30p\n' "$D2" "$AGENT"
git show "$D2:$AGENT/usr/local/lib/qubes-agent/qubes-firewall-pf" | sed -n 1,30p; echo "[rc=$?]"
run git diff --stat "$D1" "$D2" -- "$AGENT/usr/local/lib/qubes-agent/qubes-firewall-pf" "$AGENT/usr/local/lib/qubes-agent/qubesagent/firewall.py" "$AGENT/usr/local/sbin/qubes-xnb-net" "$AGENT/usr/local/sbin/qubes-setup-network"

say "finding 7: the USB driver between the tags"
run git diff --stat "$D1" "$D2" -- openbsd/kernel/qvhci openbsd/kernel-patches/0031-qvhci-usb-host-controller.patch
run git grep -n '0031' "$D2" -- openbsd/kernel-patches/SERIES

say "finding 4: the repository file at drop 2, in the source and as the project's site serves it"
run git grep -n -E '^(enabled|gpgcheck|baseurl)=' "$D2" -- dom0/qubes-bsd-guests.repo
printf '$ curl -fsS https://nio692001.github.io/qubes-bsd-guests/qubes-bsd-guests.repo | grep -n -E "^(enabled|gpgcheck|baseurl)="\n'
curl -fsS -m 60 https://nio692001.github.io/qubes-bsd-guests/qubes-bsd-guests.repo | grep -n -E '^(enabled|gpgcheck|baseurl)='; echo "[rc=$?]"

say "the drop 2 release as GitHub lists it: publication time, assets, and the release notes in full"
printf '$ curl -fsS https://api.github.com/repos/Nio692001/qubes-bsd-guests/releases/tags/openbsd-drop2 > %s/release-openbsd-drop2.json\n' "$WORK"
if curl -fsS -m 60 https://api.github.com/repos/Nio692001/qubes-bsd-guests/releases/tags/openbsd-drop2 > "$WORK/release-openbsd-drop2.json"; then
	echo "[rc=0]"
	python3 - "$WORK/release-openbsd-drop2.json" <<'PY'
import json, sys
release = json.load(open(sys.argv[1]))
print("tag_name:", release["tag_name"])
print("target_commitish:", release["target_commitish"])
print("published_at:", release["published_at"])
for asset in release["assets"]:
    print("asset:", asset["size"], "bytes", asset["name"])
print("--- release notes (body, as the API returns it) ---")
print(release["body"].replace("\r\n", "\n"))
print("--- end of release notes ---")
PY
else
	echo "[rc=$?] the API refused (anonymous quota); reading the release feed instead"
	printf '$ curl -fsS https://github.com/Nio692001/qubes-bsd-guests/releases.atom > %s/releases.atom\n' "$WORK"
	curl -fsS -m 60 https://github.com/Nio692001/qubes-bsd-guests/releases.atom > "$WORK/releases.atom"; echo "[rc=$?]"
	python3 - "$WORK/releases.atom" <<'PY'
import html, re, sys
import xml.etree.ElementTree as ET
ns = {"a": "http://www.w3.org/2005/Atom"}
for entry in ET.parse(sys.argv[1]).getroot().findall("a:entry", ns):
    if not entry.find("a:id", ns).text.endswith("/openbsd-drop2"):
        continue
    print("id:", entry.find("a:id", ns).text)
    print("updated:", entry.find("a:updated", ns).text)
    print("title:", entry.find("a:title", ns).text)
    text = html.unescape(re.sub(r"<[^>]+>", "", entry.find("a:content", ns).text))
    print("--- release notes (feed content, tags stripped) ---")
    print(re.sub(r"\n{3,}", "\n\n", text).strip())
    print("--- end of release notes ---")
PY
fi

say "the tester guide at drop 2: the lines about updates, errata and the X libraries"
printf '$ git show %s:docs/TESTER-GUIDE.md | grep -n -i -E "syspatch|errata|update|X11|libraries"\n' "$D2"
git show "$D2:docs/TESTER-GUIDE.md" | grep -n -i -E 'syspatch|errata|update|X11|libraries'; echo "[rc=$?]"

say "finding 8: the agent package of the drop 2 source against the drop 2 image"
same=0; different=0; missing=0
for f in $(git ls-tree -r --name-only "$D2" -- "$AGENT" | sed "s|^$AGENT/||"); do
	if [ -f "$ROOT/$f" ]; then
		if git show "$D2:$AGENT/$f" | cmp -s - "$ROOT/$f"; then same=$((same + 1)); else different=$((different + 1)); echo "DIFFERENT /$f"; fi
	else
		missing=$((missing + 1))
		echo "NOT RECOVERED /$f: $(git cat-file -s "$D2:$AGENT/$f") bytes in the source; listing: $(awk -F'|' -v want="/$f" '$2 == want {print $4, $7 " bytes"}' "$BODY")"
	fi
done
echo "agent package files of the drop 2 source: $same identical to the image, $different different, $missing not recovered"
echo "the three scripts that differed from the source in drop 1:"
for f in usr/local/sbin/qubes-setup-network usr/local/lib/qubes-agent/qubesdb.py usr/local/sbin/qubes-xnb-net; do
	if git cat-file -e "$D2:$AGENT/$f" 2>/dev/null; then where="in the agent package of the drop 2 source"; else where="NOT in the agent package of the drop 2 source"; fi
	if [ -f "$ROOT/$f" ] && git show "$D2:$AGENT/$f" 2>/dev/null | cmp -s - "$ROOT/$f"; then echo "SAME /$f ($where)"; else echo "DIFFERENT or missing /$f ($where)"; fi
done
echo "DROP2-03-END"

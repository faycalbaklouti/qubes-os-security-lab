#!/bin/bash
# Usage: assemble.sh WORK_DIR   Builds WORK_DIR/out/stage (the lane dir content) from WORK_DIR/out and WORK_DIR/scripts.
set -eu
W=${1:?work dir}
O=$W/out; S=$O/stage; P=$S/proof-for-publish/Nio692001__qubes-bsd-guests__openbsd-drop1
PC=$W/scripts/publish-copy.sh
rm -rf "$S"; mkdir -p "$S/logs/raw" "$S/notes" "$S/queue" "$S/scripts" "$P/logs" "$P/notes" "$P/scripts"

cp "$O/SUMMARY.md" "$O/covered-clean.md" "$O/findings.json" "$S/"
cp "$O"/notes/*.md "$S/notes/"
cp "$O"/queue/* "$S/queue/"
cp "$O"/logs/*.log "$O"/logs/*.txt "$S/logs/"
cp "$O"/raw/* "$S/logs/raw/"
gzip -9 -c "$W/fls-body.txt" > "$S/logs/image-file-listing.fls-body.txt.gz"
cp "$W/forum/t44607.json" "$S/logs/forum-thread-44607.json"
cp "$W/dom0src/qvm_template.py" "$S/logs/dom0-qvm_template.py"
cp "$W/dom0src/qvm_template_postprocess.py" "$S/logs/dom0-qvm_template_postprocess.py"
sha256sum "$W"/rel/* > "$S/logs/release-assets.sha256"
cp "$W"/scripts/*.sh "$W"/scripts/*.py "$S/scripts/"
rm -f "$S"/scripts/.tmp-*

cp "$O/proof/README.md" "$P/README.md"
cp "$O/covered-clean.md" "$P/covered-clean.md"
for f in "$O"/notes/*.md; do bash "$PC" "$f" "$P/notes/$(basename "$f")"; done
bash "$PC" "$O/logs/01-release-verify.log" "$P/logs/01-release-verify.log"
bash "$PC" "$O/logs/02-image-inspect.log" "$P/logs/02-image-inspect.log"
cp "$O/logs/03-openbsd-errata80.txt" "$P/logs/03-openbsd-errata80.txt"
cp "$O/logs/04-openbsd-erratum-015-patch.txt" "$P/logs/04-openbsd-erratum-015-patch.txt"
cp "$O/logs/05-package-site-files.txt" "$P/logs/05-package-site-files.txt"
pub() { local out=$P/logs/$1; shift; local t; t=$(mktemp); for r in "$@"; do [ -f "$O/raw/$r" ] && cat "$O/raw/$r" >> "$t"; done; bash "$PC" "$t" "$out"; rm -f "$t"; }
{ cat "$O/raw/A-install.log"; echo; echo "### dom0 files newer than the pre-install marker, listed again without LVM metadata archives (other users' qubes left out)"; cat "$O/raw/changed-files.txt"; echo "[end of list]"; } > "$O/raw/A-install.published.log"
pub 10-live-install.log A-install.published.log
pub 11-live-guide-as-written.log B0-guide-as-written.log
pub 12-live-template.log B1-template.log
pub 13-live-appvm.log B2-appvm.log
pub 14-live-filecopy.log B3-filecopy.log B3b-filecopy-normal.log
pub 15-live-inbound-fix.log B4-inbound-fix.log
pub 16-live-update.log D-update.log
pub 17-live-repo-scope.log C-repo-scope.log
pub 18-live-services-on.log E1-services-on.log E2-after-update-check.log
[ -f "$O/raw/F-netqube-smoke.log" ] && pub 20-live-netqube-smoke.log F-netqube-smoke.log
[ -f "$O/raw/G2-ntpd-window.log" ] && pub 21-live-ntpd-check.log G1-shipped-rcconf.log G2-ntpd-window.log
pub 19-live-cleanup.log Z-cleanup.log
for s in verify-release.sh inspect-image.sh errata2txt.py guest-check.sh craft.py; do bash "$PC" "$W/scripts/$s" "$P/scripts/$s"; done
for s in A-install B1-template B2-appvm B3-filecopy B3b-filecopy-normal B4-inbound-fix C-repo-scope D-update E1-services-on E2-after-update-check F-netqube-smoke G1-shipped-rcconf G2-ntpd-window Z-cleanup; do
	[ -f "$W/scripts/$s.sh" ] && bash "$PC" "$W/scripts/$s.sh" "$P/scripts/live-$s.sh"
done
if grep -rn -i -E 'u54|EXP-U|/srv/lanes|completion-2026|ip-172-|\baws[0-9]?\b|e2e1|lab2|boykopovar' "$P"; then echo "LEFTOVER internal names in the publish folder" >&2; exit 1; fi
if grep -rn -E 'LIVE_BLOCK|QUEUE_AFTER|CLEANUP_LINE|PLACEHOLDER' "$S" --include='*.md' ; then echo "UNFILLED placeholder" >&2; exit 1; fi
find "$S" -type f | sort | sed "s#^$S/##"
du -sh "$S" "$P"

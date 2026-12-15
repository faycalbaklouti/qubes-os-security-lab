#!/bin/bash
# usage: final-checks.sh <last prose round>
set -u
N=$1
W=/srv/lanes/EXP-U35-F07-FABLE/work
T=$W/mr-r12
I=/srv/lanes/council/EXP-U35-F07-MR/round-$N/inputs
PF=$W/pf-r9/virgl__virglrenderer__amdgpu-gem-blob-size
SC=/root/.omo/agent/skills/qubes-description-quality/tools/style-check
G=/srv/lanes/EXP-U35-F07-FABLE/tmp/wt-fable
MSG=/srv/lanes/EXP-U35-F07-FABLE/tmp/final-commit-msg.txt
cd "$W"
echo "final checks $(date -u +%FT%TZ), Claude Opus 5.5"
cmp "$I/mr-body.md" "$T/mr-body.md" && echo "mr-body.md == round-$N input"
cmp "$I/mr-title.txt" "$T/mr-title.txt" && echo "mr-title.txt == round-$N input"
sha256sum "$T/mr-title.txt" "$T/mr-body.md"
echo "== pr-body"
"$SC" --kind pr-body --repo virgl/virglrenderer --title "$(cat "$T/mr-title.txt")" "$T/mr-body.md" 2>&1 | grep -v '^INFO \(S3\|W7\|S2\)' | tail -5
git -C "$G" log -1 --format=%B > "$MSG"
echo "== commit-msg"
"$SC" --kind commit-msg --repo virgl/virglrenderer "$MSG" 2>&1 | tail -2
echo "== shape"
"$SC" --kind shape --git "$G" --base 00f0626ffb5f93f7b5afbb082f2cae5ac98f6c18 2>&1 | tail -5
echo "== proof README (issue)"
"$SC" --kind issue --repo virgl/virglrenderer "$PF/README.md" 2>&1 | grep -v '^INFO \(S3\|W7\|S2\)' | tail -4
echo "== tested-paragraph (comment)"
"$SC" --kind comment --repo virgl/virglrenderer "$PF/tested-paragraph.md" 2>&1 | grep -v '^INFO \(S3\|W7\|S2\)' | tail -2
echo "== name scan"
grep -n -i -E 'aws|e2e1|perf[23]bm|qubes-lab|boot_id|ksm|lane|EXP-U35|/srv/|ip-172|172\.31|council|ubuntu@|root@' \
  "$T/mr-body.md" "$T/mr-title.txt" | head -3
grep -rln -i -E 'aws|e2e1|perf[23]bm|qubes-lab|boot_id|EXP-U35|/srv/|ip-172|172\.31|council' "$PF" | grep -v 'run-all.sh' | head -3
echo "name scan done"
echo "== tree"
git -C "$G" rev-parse HEAD HEAD^{tree}
echo "== upstream"
git ls-remote https://gitlab.freedesktop.org/virgl/virglrenderer.git refs/heads/main
git -C /srv/lanes/EXP-U35-F07-FABLE/tmp/virglrenderer fetch -q origin main
git -C /srv/lanes/EXP-U35-F07-FABLE/tmp/virglrenderer merge-tree --write-tree origin/main ff1e0496d8c4d99d081c75479b01227925a0dec2 \
  && echo "ff1e0496 merges with origin/main without conflict"
git -C /srv/lanes/EXP-U35-F07-FABLE/tmp/virglrenderer diff --stat 00f0626ffb5f93f7b5afbb082f2cae5ac98f6c18 origin/main -- src/drm | tail -1
echo "src/drm diff since 00f0626f printed above (empty means none)"

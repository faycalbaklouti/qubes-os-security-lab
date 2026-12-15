#!/bin/sh
set -eu
L=/srv/lanes/RESUBMIT-CODE-core-qrexec
R=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-qrexec
S='ssh -o BatchMode=yes'
rsync -a -e "$S" "$L/PR-263/" "aws:$R/PR-263/"
rsync -a -e "$S" --exclude NOTES.md --exclude CREDIT-BLIP-HANDOFF.md --exclude __pycache__ "$L/notes/" "aws:$R/notes/"
rsync -a -e "$S" "$L/notes/NOTES.md" "aws:$R/NOTES.md"
rsync -a -e "$S" "$L/SUMMARY.md" "$L/TRACKER-NOTES.md" "aws:$R/"
manifest() {
    find PR-263 notes NOTES.md SUMMARY.md TRACKER-NOTES.md -type f ! -name '*.pyc' | LC_ALL=C sort | xargs sha256sum
}
cd "$L"
mkdir -p tmp/a3/stage
rm -rf tmp/a3/stage/*
cp -a PR-263 tmp/a3/stage/
mkdir tmp/a3/stage/notes
find notes -maxdepth 1 -type f ! -name NOTES.md ! -name CREDIT-BLIP-HANDOFF.md -exec cp -a {} tmp/a3/stage/notes/ \;
cp -a notes/NOTES.md SUMMARY.md TRACKER-NOTES.md tmp/a3/stage/
(cd tmp/a3/stage && manifest) > tmp/a3/manifest-local.txt
$S aws "cd $R && find PR-263 notes NOTES.md SUMMARY.md TRACKER-NOTES.md -type f ! -name '*.pyc' | LC_ALL=C sort | xargs sha256sum" > tmp/a3/manifest-remote.txt
rm -rf tmp/a3/stage
echo "local files:  $(wc -l < tmp/a3/manifest-local.txt)"
echo "remote files: $(wc -l < tmp/a3/manifest-remote.txt)"
if diff tmp/a3/manifest-local.txt tmp/a3/manifest-remote.txt > tmp/a3/manifest.diff; then
    echo "MANIFEST SAME $(sha256sum < tmp/a3/manifest-local.txt | cut -c1-16)"
else
    echo "MANIFEST DIFFERS"
    head -20 tmp/a3/manifest.diff
fi

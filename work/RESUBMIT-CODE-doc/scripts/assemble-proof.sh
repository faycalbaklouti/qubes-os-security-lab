#!/bin/bash
set -eu
L=/srv/lanes/RESUBMIT-CODE-doc
P=$L/proof-work/restore
PF1=$L/proof-for-publish/QubesOS__qubes-doc__1787-connecttcp-one-port
PF2=$L/proof-for-publish/QubesOS__qubes-doc__1788-extract-only-verified-parts
DT=$L/PR-1788/design-tests
map() { sed -e 's/e2e-rcdoc-vault/vault/g' "$1" > "$2"; }

build_log() {
  local branch=$1 file=$2 what=$3
  local start; start=$(sed -n '1s/.* \(20[0-9T:-]*Z\)$/\1/p' $L/logs/ci-build.txt)
  echo "Read the Docs builds this repository with Python 3.13, the pinned requirements.txt and warnings as errors (.readthedocs.yaml: fail_on_warning)."
  echo "The same two commands, in a docker.io/library/python:3.13 container, $start:"
  echo "    python -m pip install --exists-action=w --no-cache-dir -r requirements.txt"
  echo "    python -m sphinx -T -W --keep-going -b html -d <out>/doctrees -D language=en . <out>/html"
  sed -n '2,4p' $L/logs/ci-build.txt
  grep '^origin-main (' $L/logs/ci-build.txt | sed -e 's/^origin-main (/qubes-doc main (/'
  grep "^$branch (" $L/logs/ci-build.txt | sed -e "s/^$branch (/this change (/"
  echo "last lines of the build log of this change:"
  tail -3 $L/logs/ci-build-$branch.txt | sed -e "s|\.\./out-$branch|<out>|" -e 's/^/    /'
  echo "sphinx-lint $(sed -n 's/^sphinx-lint //p' $L/logs/lint.txt) on $file: main: $(sed -n "s|^LINT origin-main $file: \(.*\)  (exit 0)$|\1|p" $L/logs/lint.txt) This change: $(sed -n "s|^LINT $branch $file: \(.*\)  (exit 0)$|\1|p" $L/logs/lint.txt)"
}

# 1787
{
  build_log doc-connecttcp-port user/security-in-qubes/firewall.rst firewall
  echo "policy lines in the built firewall.html of this change:"
  python3 $L/scripts/readback.py firewall $L/sphinx/out-doc-connecttcp-port/html/user/security-in-qubes/firewall.html
} > $PF1/logs/sphinx-build.txt
rm -f $PF1/patch/*.patch; cp $L/PR-1787/0001-*.patch $PF1/patch/

# 1788
for f in 00-commands.txt 10-restore.txt 20-flips-compressed.txt 21-flips-uncompressed.txt 30-step6.txt 40-last-part-without-data.txt; do map $P/logs/$f $PF2/logs/$f; done
rm -rf $PF2/logs/trials; mkdir $PF2/logs/trials
for f in $P/trials/*.txt; do map $f $PF2/logs/trials/$(basename $f); done
rm -rf $PF2/cmds; cp -r $P/cmds $PF2/cmds
for f in $P/scripts/*; do cp $f $PF2/scripts/; done
rm -f $PF2/logs/design/timing.out $PF2/scripts/design/timing.sh
for f in consumer-test design-tests final-form-tests symlink-tests mktemp-fails step6-link-test name-with-space-test; do
  cp $DT/$f.out $PF2/logs/design/; cp $DT/$f.sh $PF2/scripts/design/
done
cp $DT/timing-bare-metal.out $PF2/logs/design/
sed -e 's/RESUBMIT-CODE-doc/restore-timing/g' $L/proof-work/dom0/timing-dom0.sh > $PF2/scripts/design/timing-bare-metal.sh
mkdir -p $PF2/scripts/design/step6-commands
cp $DT/cmds6/prhead-step6.sh $PF2/scripts/design/step6-commands/open-pr-head-step6.sh
cp $DT/cmds6/changed-step6.sh $PF2/scripts/design/step6-commands/this-change-step6.sh
{
  build_log doc-emergency-restore-verify user/how-to-guides/backup-emergency-restore-v4.rst restore
  echo "code blocks on the built restore page: $(python3 $L/scripts/readback.py count $L/sphinx/out-origin-main/html/user/how-to-guides/backup-emergency-restore-v4.html) on main, $(python3 $L/scripts/readback.py count $L/sphinx/out-doc-emergency-restore-verify/html/user/how-to-guides/backup-emergency-restore-v4.html) with this change. Steps 6 and 8 in the built HTML of this change:"
  python3 $L/scripts/readback.py restore $L/sphinx/out-doc-emergency-restore-verify/html/user/how-to-guides/backup-emergency-restore-v4.html
} > $PF2/logs/sphinx-build.txt
rm -f $PF2/patch/*.patch; cp $L/PR-1788/0001-*.patch $PF2/patch/
rm -rf $L/scripts/__pycache__
echo "assembled $(date -u +%FT%TZ)"

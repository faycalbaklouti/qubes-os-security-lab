#!/bin/bash
# C1: extra checks for antievilmaid#49
set -uo pipefail
L=/srv/qubes-lab/runs/completion-20261212/C1-review-fable; W=$L/work-aem
echo "== 7. anti-evil-maid-install lines 157-186 at PR head: OLD_LABEL read from the device is not validated before mv"
sed -n '157,186p' "$W/tree-pr-49/sbin/anti-evil-maid-install" > "$W/install-snippet.sh"
F=$W/fakevar; rm -rf "$F"; mkdir -p "$F/lib/anti-evil-maid/aem" "$F/log"; echo "journal" > "$F/log/messages"
( set -euo pipefail; shopt -s expand_aliases
  LABEL_PREFIX=aem; AEM_DIR=$F/lib/anti-evil-maid; LABEL_SUFFIX=.new; LABEL=aem.new; PART_DEV=/dev/fake
  lsblk() { echo 'aem/../../../log'; }      # label of the attacker-prepared stick (16 chars, valid for ext4)
  alias replace=false; log() { :; }; e2label() { :; }; mkfs.ext4() { :; }
  . "$W/install-snippet.sh" ) 2>&1 | sed "s|$F|<var>|g"
[ -e "$F/log/messages" ] && echo "RESULT: <var>/log untouched" || echo "RESULT: <var>/log was MOVED to <var>/lib/anti-evil-maid/aem.new: $(ls "$F/lib/anti-evil-maid/aem.new" 2>/dev/null)"
echo "== 8. validlabel and non-ASCII letters per locale (bash =~ ranges are locale dependent)"
for loc in C en_US.UTF-8; do ( export LC_ALL=$loc; shopt -s expand_aliases; . "$W/tree-pr-49/sbin/anti-evil-maid-lib" 2>/dev/null; validlabel "aemé" && echo "$loc: aemé accepted" || echo "$loc: aemé rejected" ); done

#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
echo "now=$(date -u +%FT%TZ)"
echo "===== queue files that mention 11414 or core-admin 1033 (items, claimed, held, done)"
for d in items claimed held done; do grep -l -r -E "qubes-issues/issues/11414|qubes-issues#11414|qubes-core-admin/pull/1033|qubes-core-admin#1033" $R/JUDGE-QUEUE/$d 2>/dev/null | sed "s|$R/JUDGE-QUEUE/||"; done
echo "===== claimed dirs for those ids"; ls -d $R/JUDGE-QUEUE/claimed/*1033* $R/JUDGE-QUEUE/claimed/*11414* $R/JUDGE-QUEUE/claimed/*U23* 2>/dev/null
echo "===== TIGHTEN-POSTS r09 .md next to the item"; head -c 700 $R/JUDGE-QUEUE/items/TIGHTEN-POSTS-20261214-r09-QubesOS-qubes-core-admin-1033.md 2>/dev/null; echo
echo "===== ACTIONS rows after 14 Dec 07:35 that mention them"; grep -n -E "11414|core-admin#1033|pull/1033" /srv/qubes-lab/tracker/ops/completion-2026-12-12/ACTIONS.md | cut -c1-220 | tail -n 8
echo "===== other lanes named CLOSE-*"; ls -d $R/CLOSE-* 2>/dev/null
echo "===== an example close-with-comment item, if any"; grep -l -r '"kind": *"close' $R/JUDGE-QUEUE/items $R/JUDGE-QUEUE/done 2>/dev/null | head -5

#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
cd /srv/qubes-lab/repos/qubes-app-linux-usb-proxy
echo "== on_device_list_attached: pre-fbe494a2 vs main"
diff <(git show fbe494a2~1:qubesusbproxy/core3ext.py | sed -n '/def on_device_list_attached/,/@qubes.ext.handler/p') <(git show origin/main:qubesusbproxy/core3ext.py | sed -n '/def on_device_list_attached/,/@qubes.ext.handler/p') && echo "IDENTICAL"
git show fbe494a2 --stat --format='%H %s' | head -4
echo "== fbe494a2 vs its revert: whole-file revert?"; git diff fbe494a2~1 9d4e53d~1 --stat -- qubesusbproxy/core3ext.py | tail -1; git show 9d4e53d --stat | tail -2
echo "== video-companion default policy at 59c77ad4"
cd /srv/qubes-lab/repos/qubes-video-companion && git show 59c77ad47812a9d540879420c1687540ee093257:qubes-rpc/policies/90-default-video-companion.policy | cat -n
git show 59c77ad47812a9d540879420c1687540ee093257:sender/webcam.py | sed -n '30,46p' | cat -n
echo "== qubes-ipv6-disabled.nft at 573c5c05"
cd /srv/qubes-lab/repos/qubes-core-agent-linux && git show 573c5c057134b6966c2d507e671d7f55dfbd5e1b:network/qubes-ipv6-disabled.nft | cat -n | head -40
echo "== qubes-setup-dnat-to-ns L130-155 at 573c5c05"; git show 573c5c057134b6966c2d507e671d7f55dfbd5e1b:network/qubes-setup-dnat-to-ns | sed -n '125,155p' | cat -n
echo "== sibling qi-8 template diff"; cd $R/RESUBMIT-ISSUES-qi-8/ISSUE-qubes-issues-11408 2>/dev/null && { ls; diff body.tmpl.md body.md; }
grep -n -i -E 'tmpl|model line|review list' $R/RESUBMIT-ISSUES-qi-8/NOTES.md 2>/dev/null | head -12

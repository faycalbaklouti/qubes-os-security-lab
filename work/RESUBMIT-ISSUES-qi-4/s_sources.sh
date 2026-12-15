#!/bin/bash
set -u
L=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ISSUES-qi-4
cd /srv/qubes-lab/repos || exit 1
mkdir -p $L
blk() { echo; echo "## $1 at $2: $3 lines $4"; echo; echo '```'; git -C $1 show "$2:$3" | sed -n "$4p" | nl -ba -v ${4%%,*}; echo '```'; }
for n in 11373 11374 11375 11376 11377 11378 11379 11380; do mkdir -p $L/ISSUE-qubes-issues-$n; done
{ echo "# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11373)"
  blk qubes-core-admin 16d5a7333423497c0dcfd4ced50a69e958b0743b qubes-rpc/qubes.GetDate 36,53
  blk qubes-core-admin 16d5a7333423497c0dcfd4ced50a69e958b0743b qubes-rpc-policy/90-default.policy 33,36
  echo; echo "16d5a733 is tag v4.3.53 (qubes-core-dom0 4.3.53)."; } > $L/ISSUE-qubes-issues-11373/SOURCES.md
{ echo "# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11374)"
  blk qubes-core-admin a9419362d5b9acfb72f855c8037f8d7323180505 qubes/api/admin.py 1425,1460
  blk qubes-core-admin a9419362d5b9acfb72f855c8037f8d7323180505 qubes/api/admin.py 1495,1515
  echo; echo "## Branches containing c62902d2"; echo; echo '```'; git -C qubes-core-admin log -1 --format='%h %s (author %an, %ad)' c62902d2; git -C qubes-core-admin branch -r --contains c62902d2; echo "release4.3 has _get_template_feature_options: $(git -C qubes-core-admin grep -c _get_template_feature_options origin/release4.3 -- qubes/api/admin.py || echo no)"; git -C qubes-core-admin show origin/main:version; git -C qubes-core-admin show origin/release4.3:version; echo '```'; } > $L/ISSUE-qubes-issues-11374/SOURCES.md
{ echo "# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11375)"
  blk qubes-core-agent-linux 573c5c057134b6966c2d507e671d7f55dfbd5e1b network/qubes-iptables 29,68
  echo; echo "## The commit that renamed the loop values"; echo; echo '```'; git -C qubes-core-agent-linux log -1 --format='%h %ad %an: %s' --date=short 28b95535; git -C qubes-core-agent-linux show 28b95535 -- network/qubes-iptables | grep -E '^[-+].*(ip6tables|ipv6|start ipv4)'; echo '```'; } > $L/ISSUE-qubes-issues-11375/SOURCES.md
{ echo "# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11376)"
  blk qubes-core-agent-linux 573c5c057134b6966c2d507e671d7f55dfbd5e1b network/qubes-setup-dnat-to-ns 100,154
  echo; echo "conntrack in the whole file: $(git -C qubes-core-agent-linux show 573c5c05:network/qubes-setup-dnat-to-ns | grep -c conntrack) matches"; } > $L/ISSUE-qubes-issues-11376/SOURCES.md
{ echo "# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11377)"
  blk qubes-core-qrexec 205db68abd6d89dff1bc03bce8ce0c88749b7248 daemon/qrexec-daemon.c 182,186
  blk qubes-core-qrexec 205db68abd6d89dff1bc03bce8ce0c88749b7248 daemon/qrexec-daemon.c 1545,1556
  echo; echo "205db68a is tag v4.3.15 (qubes-core-qrexec 4.3.15)."; } > $L/ISSUE-qubes-issues-11377/SOURCES.md
{ echo "# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11378)"
  blk qubes-core-qrexec 205db68abd6d89dff1bc03bce8ce0c88749b7248 qubes-rpc-dom0/policy.RegisterArgument 125,150
  blk qubes-core-qrexec 205db68abd6d89dff1bc03bce8ce0c88749b7248 daemon/qrexec-daemon.c 200,208
  echo; echo "205db68a is tag v4.3.15."; } > $L/ISSUE-qubes-issues-11378/SOURCES.md
{ echo "# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11379)"
  blk qubes-app-linux-usb-proxy 4591e95c053a7092b42cee2216739e1d217ac4e5 qubesusbproxy/core3ext.py 640,660
  echo; echo "## Where fbe494a2 is"; echo; echo '```'; git -C qubes-app-linux-usb-proxy log -1 --format='%h %ad %an: %s' --date=short fbe494a2; git -C qubes-app-linux-usb-proxy branch -r --contains fbe494a2; echo "tags containing it: $(git -C qubes-app-linux-usb-proxy tag --contains fbe494a2 | grep -v '^mm_' | tr '\n' ' ')(none listed means no release tag)"; echo '```'; } > $L/ISSUE-qubes-issues-11379/SOURCES.md
{ echo "# Source lines behind the permalinks in body.md (QubesOS/qubes-issues#11380)"
  blk qubes-video-companion 59c77ad47812a9d540879420c1687540ee093257 sender/webcam.py 25,45
  blk qubes-video-companion 59c77ad47812a9d540879420c1687540ee093257 qubes-rpc/policies/90-default-video-companion.policy 1,16
  echo; echo "59c77ad4 is origin/release4.3 (version 4.3.2-1)."; } > $L/ISSUE-qubes-issues-11380/SOURCES.md
wc -l $L/ISSUE-qubes-issues-*/SOURCES.md

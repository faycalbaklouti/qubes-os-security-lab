#!/bin/bash
set -u
L=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ISSUES-qi-4; T=/srv/qubes-lab/tracker; R=/srv/qubes-lab/repos
c() { mkdir -p $L/ISSUE-qubes-issues-$1/context; echo $L/ISSUE-qubes-issues-$1/context/$2; }
git -C $R/qubes-core-admin show 16d5a7333423497c0dcfd4ced50a69e958b0743b:qubes-rpc/qubes.GetDate | cat -n > $(c 11373 r2-qubes.GetDate-16d5a733.txt)
git -C $R/qubes-core-agent-linux show 573c5c057134b6966c2d507e671d7f55dfbd5e1b:network/qubes-iptables | cat -n > $(c 11375 r2-qubes-iptables-573c5c05.txt)
git -C $T show 93dc0d123fed1a986d58c7b78d8b26780d1f90ff:proofs/QubesOS__qubes-core-agent-linux__710/README.md > $(c 11375 r2-permalink-710-README-93dc0d12.md)
git -C $R/qubes-core-agent-linux show 573c5c057134b6966c2d507e671d7f55dfbd5e1b:network/qubes-setup-dnat-to-ns | cat -n > $(c 11376 r2-qubes-setup-dnat-to-ns-573c5c05.txt)
git -C $T show 45bb8ffe83c50a19f3171df1a3eb1cefc30ea542:proofs/QubesOS__qubes-core-agent-linux__711/README.md > $(c 11376 r2-permalink-711-README-45bb8ffe.md)
{ git -C $R/qubes-core-qrexec log --format='%h %s' 4fe2cee^1..4fe2cee^2; git -C $R/qubes-core-qrexec show --stat --format='%h %an %ad%n%s%n%b' 0a3835f; git -C $R/qubes-core-qrexec merge-base --is-ancestor 0a3835f v4.3.15 && echo "0a3835f is in v4.3.15"; } > $(c 11377 r2-qrexec-244.txt) 2>&1
{ echo "== qubes-rpc-dom0/policy.RegisterArgument at origin/main"; git -C $R/qubes-core-qrexec log -1 --format='%H %ad' origin/main; git -C $R/qubes-core-qrexec show origin/main:qubes-rpc-dom0/policy.RegisterArgument | cat -n; echo "== at 205db68 (v4.3.15)"; git -C $R/qubes-core-qrexec show 205db68abd6d89dff1bc03bce8ce0c88749b7248:qubes-rpc-dom0/policy.RegisterArgument | cat -n; echo "== 662cbf08"; git -C $R/qubes-core-qrexec show 662cbf08; git -C $R/qubes-core-qrexec merge-base --is-ancestor 662cbf08 v4.3.15 && echo in-v4.3.15 || echo "662cbf08 is not in v4.3.15"; } > $(c 11378 r2-registerargument.txt) 2>&1
{ git -C $R/qubes-app-linux-usb-proxy show 9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2; echo "== core3ext.py on origin/main, lines 640-680"; git -C $R/qubes-app-linux-usb-proxy log -1 --format='%H %ad' origin/main; git -C $R/qubes-app-linux-usb-proxy show origin/main:qubesusbproxy/core3ext.py | cat -n | sed -n 640,680p; } > $(c 11379 r2-usbproxy-revert-9d4e53d7.txt) 2>&1
for f in README.md usb-before-main.txt usb-shipped.txt; do git -C $T show 7dca3f82a69859c73bf7ed7678829d788f2cfe9f:proofs/QubesOS__qubes-app-linux-usb-proxy__65/$f > $(c 11379 r2-permalink-65-$f); done
for f in README.md t48.log t48.sh; do git -C $T show 1c4ca704385d90627b0f0ba319b5db6e0a38c78d:proofs/QubesOS__qubes-video-companion__48/$f > $(c 11380 r2-permalink-48-$f); done
{ git -C $R/qubes-video-companion show 59c77ad47812a9d540879420c1687540ee093257:sender/webcam.py | cat -n | sed -n 20,50p; echo "== qubes-rpc/policies/90-default-video-companion.policy"; git -C $R/qubes-video-companion show 59c77ad47812a9d540879420c1687540ee093257:qubes-rpc/policies/90-default-video-companion.policy | cat -n; } > $(c 11380 r2-webcam-and-policy-59c77ad4.txt) 2>&1
ls -la $L/ISSUE-qubes-issues-*/context/r2-* | awk '{print $5, $9}'
for n in 11373 11374 11375 11376 11377 11378 11379 11380; do ls -d /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-ISSUES-qi-4-$n 2>&1; done

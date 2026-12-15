#!/bin/bash
set -e
L=/srv/qubes-lab/runs/completion-20261212/MV2-T; cd $L
FW=proof/mirage__qubes-mirage-firewall__243-244
DH=proof/palainp__qubes-mirage-dnshole__14
rm -rf $FW $DH; mkdir -p $FW/out $FW/scripts $FW/build/logs $FW/build/kernels $FW/harness/logs $DH/out $DH/scripts $DH/build/logs $DH/build/kernels

cp -r e2e/fw/out/. $FW/out/
cp e2e/fw/{case.sh,reload.sh,topo.sh,setup.sh,run_cases.sh,run_cases2.sh,chain2.sh,chain3.sh,cleanup.sh,common.sh,net-prep.sh,client.py,responder.py,sniff.py,analyze.py,probes.env,plan.txt,plan2.txt,plan3.txt} $FW/scripts/
cp e2e/fw/rules-* $FW/scripts/
cp e2e/fw/run-all.log e2e/fw/run-all2.log e2e/fw/run-all3.log e2e/fw/setup.log $FW/scripts/ 2>/dev/null || true
cp build/build.sh build/run-builds.sh build/merge.sh build/logs/builds.summary $FW/build/
cp build/logs/build-fw-*.log $FW/build/logs/
cp build/kernels/fw-*.opam.locked $FW/build/kernels/
cp build/kernels.sha256 $FW/build/
cp harness/nat-harness.sh harness/nat-t.ml harness/nat-dune $FW/harness/
cp harness/logs/nat-harness.log $FW/harness/logs/
cp drafts/proof/fw-README.md $FW/README.md
cp drafts/proof/fw-243.md $FW/243.md
cp drafts/proof/fw-244.md $FW/244.md
cp drafts/proof/question-239-point3.md $FW/question-239-point3.md

cp -r e2e/dh/out/. $DH/out/
cp e2e/dh/{run_dnshole2.sh,dnshole_e2e.py,sniff_pcap.py} $DH/scripts/
cp -r e2e/dh/bl $DH/scripts/
cp e2e/fw/common.sh $DH/scripts/
cp e2e/dh/run-all-2.log $DH/scripts/run-all.log
cp build/build.sh build/run-builds.sh $DH/build/
cp build/logs/build-dh-*.log $DH/build/logs/
cp build/kernels/dh-*.opam.locked $DH/build/kernels/
grep dh- build/kernels.sha256 > $DH/build/kernels.sha256
cp drafts/proof/dh-README.md $DH/README.md

python3 drafts/mktraces.py e2e/fw/out e2e/dh/out drafts/traces
cp drafts/traces/traces-243.md drafts/traces/traces-244.md $FW/
cp drafts/traces/traces-dh14.md $DH/traces.md

grep -rlE 'perf3bm|198\.244\.200\.57|qubes-lab-aws2' $FW $DH | while read -r f; do
  case "$f" in *.pcap) continue;; esac
  sed -i -E 's/\bperf3bm\b/bare-metal host 2/g; s/\b198\.244\.200\.57\b/<lab-host-ip>/g; s/\bqubes-lab-aws2\b/lab host/g' "$f"
done
echo "left after scrub:"; grep -rlE 'perf3bm|198\.244\.200\.57|qubes-lab-aws2' $FW $DH || echo none
grep -rlE 'ghp_|github_pat_|BEGIN [A-Z ]*PRIVATE KEY|AKIA[0-9A-Z]{16}' $FW $DH || echo no-secrets
du -sh $FW $DH

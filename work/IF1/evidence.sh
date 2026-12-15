#!/bin/bash
# lane IF1: freshness and source-ref evidence for both proofs
LD=/srv/qubes-lab/runs/completion-20261212/IF1
{
echo "# Newest qubes-core-admin-client in the Qubes R4.3 dom0 repositories, $(date -u +%FT%TZ)"
for r in current current-testing security-testing; do
  u=https://yum.qubes-os.org/r4.3/$r/host/fc41/rpm/
  echo "$u: $(curl -s $u | grep -oE 'qubes-core-admin-client-4\.[0-9]+\.[0-9]+-[0-9]+\.fc41\.noarch\.rpm' | sort -uV | tail -2 | tr '\n' ' ')"
done
} > /tmp/if1-repo-versions.txt
{
echo "# git refs used (upstream QubesOS/qubes-core-admin-client, fetched $(date -u +%FT%TZ))"
cd $LD/cac && git fetch -q origin && for ref in origin/main origin/release4.3 'v4.3.36^{commit}' vm-klass-dom0 qvm-device-ls-s-filter r43-vm-klass-dom0 r43-qvm-device-ls-s-filter; do echo "$ref $(git rev-parse $ref)"; done
echo "release4.3 described as: $(git describe --tags origin/release4.3)"
} > /tmp/if1-source-refs.txt
for P in $LD/proof/*/; do cp /tmp/if1-repo-versions.txt $P/logs/repo-versions.txt; cp /tmp/if1-source-refs.txt $P/logs/source-refs.txt; done
rm -f /tmp/if1-repo-versions.txt /tmp/if1-source-refs.txt
cat $LD/proof/QubesOS__qubes-core-admin-client__vm-klass-dom0/logs/repo-versions.txt $LD/proof/QubesOS__qubes-core-admin-client__vm-klass-dom0/logs/source-refs.txt

set -u
mkdir -p /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM/{scripts,src,logs,proof,planned}
cd /srv/qubes-lab/runs/completion-20261212/ADV20-REMOTEVM
{ echo "lane ADV20-REMOTEVM started $(date -u +%FT%TZ)"; echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"; } >> logs/lane.log
df -h /srv | tail -1
cd src
if [ ! -d qubes-core-qrexec ]; then git clone -q https://github.com/QubesOS/qubes-core-qrexec 2>&1 | tail -2; fi
cd qubes-core-qrexec && git fetch -q origin 2>&1 | tail -2
echo "main: $(git rev-parse origin/main) $(git log -1 --format='%ci %s' origin/main)"
echo "release4.3: $(git rev-parse origin/release4.3) $(git log -1 --format='%ci %s' origin/release4.3)"
git tag --contains origin/release4.3 2>/dev/null | tail -3
git describe --tags origin/main origin/release4.3 2>&1 | tail -2
echo "--- version file"; cat version
echo "--- docs mentioning RemoteVM (qrexec repo)"
grep -rIl -i -e remotevm -e relayvm -e transport_rpc . --exclude-dir=.git | head -40

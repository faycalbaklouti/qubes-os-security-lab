set -e
rm -rf /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/ben-threads-2.old
ls /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/ | grep -c ben2
[ -e /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/STATUS ] && mv /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/STATUS /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/STATUS.prev-$(date -u +%Y%m%dT%H%M%SZ)
printf '%s\n' "done: ben-grande's 17 Dec answers on QubesOS/qubes-core-admin#1029 handled; queued (priority maintainer) the #1029 revision to two HVM integration tests (tree a5de6b3f; on bare metal test_116 fails on stock, passes with the #231/#78 builds, fails again), the handler move as a draft PR (tree ef1bd7e4, asks how a failed detach should be handled), and one reply per review thread (net.py asks what a Windows test should check)" > /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/STATUS
cat /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029/STATUS

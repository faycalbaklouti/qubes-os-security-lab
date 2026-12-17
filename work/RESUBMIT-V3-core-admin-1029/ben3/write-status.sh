set -e
D=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-1029
ls /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/ | grep -c 'RESUBMIT-V3-core-admin-1029-ben3-'
[ -e $D/STATUS ] && mv $D/STATUS $D/STATUS.prev-$(date -u +%Y%m%dT%H%M%SZ)
printf '%s\n' "done: ben-grande's 21:15 UTC review of draft QubesOS/qubes-core-admin#1044 answered; queued (priority maintainer) a pr-revision (new first commit catches a qube's libvirt error in the default_netvm loop and goes on, tree 6ffe600d; on bare metal the posted package left qube-3 on the old net qube and the revision moved it and saved the default) and a reply that asks whether a failed detach should also block traffic through the old net qube; #1044 stays a draft" > $D/STATUS
cat $D/STATUS

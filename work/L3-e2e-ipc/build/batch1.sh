#!/bin/bash
B=/srv/qubes-lab/runs/completion-20261212/L3-e2e-ipc/build; S=/srv/qubes-lab/runs/completion-20261212/L3-e2e-ipc/src
Q4="rpm_spec/qubes-qrexec.spec rpm_spec/qubes-qrexec-vm.spec"; Q1="rpm_spec/qubes-qrexec.spec rpm_spec/qubes-qrexec-dom0.spec"
D1="rpm_spec/qubes-db.spec rpm_spec/qubes-db-dom0.spec"; D4="rpm_spec/qubes-db.spec rpm_spec/qubes-db-vm.spec"
run() { nice -n 5 $B/build.sh "$@" >> $B/batch1.log 2>&1; }
( run qrexec-257 $S/wt-qrexec-257 44 .fc44.l3pr257 $Q4; run qrexec-261 $S/wt-qrexec-261 44 .fc44.l3pr261 $Q4; run vchan-49 $S/wt-qubes-core-vchan-xen-49 44 .fc44.l3pr49 rpm_spec/libvchan.spec ) &
( run qrexec-256 $S/wt-qrexec-256 41 .fc41.l3pr256 $Q1; run qrexec-261 $S/wt-qrexec-261 41 .fc41.l3pr261 $Q1; run qrexec-262 $S/wt-qrexec-262 41 .fc41.l3pr262 $Q1 ) &
( run qdb-base $S/wt-qubes-core-qubesdb-base 41 .fc41.l3base $D1; run qdb-88 $S/wt-qubes-core-qubesdb-88 41 .fc41.l3pr88 $D1; run qdb-89 $S/wt-qubes-core-qubesdb-89 41 .fc41.l3pr89 $D1 ) &
( run utils-156 $S/wt-utils-156 44 .fc44.l3pr156 rpm_spec/qubes-utils.spec; run sg2-base $S/wt-sg2-base 44 .fc44.l3base rpm_spec/split-gpg2.spec; run sg2-43 $S/wt-qubes-app-linux-split-gpg2-43 44 .fc44.l3pr43 rpm_spec/split-gpg2.spec; run sg2dom0-43 $S/wt-qubes-app-linux-split-gpg2-43 41 .fc41.l3pr43 rpm_spec/split-gpg2-dom0.spec; run qdb-base $S/wt-qubes-core-qubesdb-base 44 .fc44.l3base $D4; run qdb-89 $S/wt-qubes-core-qubesdb-89 44 .fc44.l3pr89 $D4 ) &
wait; echo BATCH1 DONE >> $B/batch1.log

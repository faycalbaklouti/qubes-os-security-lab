#!/bin/bash
set -euo pipefail
R=/srv/qubes-lab/runs/completion-20261212
A=$R/XK-e2e/proof
B=$R/XK-e2e2
O=$B/publish/xen__staging-rfc-e2e-2026-12-12
rm -rf "$O"; mkdir -p "$O"
c() { mkdir -p "$O/$1"; shift_dir=$1; shift; for f in "$@"; do cp "$f" "$O/$shift_dir/"; done; }
c xen-vtd-fault-regs-rmrr-1 $A/xen-vtd-fault-regs-rmrr-1/*
c xen-vtd-fault-regs-rmrr-2 $A/xen-vtd-fault-regs-rmrr-2/*
mkdir -p $O/xen-vtd-fault-regs-rmrr-2/regression-full-dom0
cp $B/proof-vtd/* $O/xen-vtd-fault-regs-rmrr-2/regression-full-dom0/
c xen-libxl-qmp-early-reply-1 $A/xen-libxl-qmp-early-reply-1/*
c xen-hvm-mtrr-save-1 $A/xen-hvm-mtrr-save-1/serial-mtrr-debugn.log $A/xen-hvm-mtrr-save-1/serial-mtrr-debugy.log $A/xen-hvm-mtrr-save-1/serial-stock-debugy.log $A/xen-hvm-mtrr-save-1/stock-debugy-e2e.log $A/xen-hvm-mtrr-save-1/patched-debugn-e2e.log $A/xen-hvm-mtrr-save-1/patched-debugy-e2e.log
c xen-hypfs-path-buffer-1 $A/xen-hypfs-path-buffer-1/stock-debugn-e2e.log $A/xen-hypfs-path-buffer-1/patched-debugn-e2e.log $A/xen-hypfs-path-buffer-1/patched-debugy-e2e.log $A/xen-hypfs-path-buffer-1/serial-*.log
c xen-vchan-socket-proxy-eagain-1 $A/xen-vchan-socket-proxy-eagain-1/*
c 01-vpic-poll-lock-1 $A/01-vpic-poll-lock-1/patched-dom0.log $A/01-vpic-poll-lock-1/patched-serial.log $B/proof-vpic/*
c 02-vcpu-time-remote-update-1 $B/proof-time/* $A/02-vcpu-time-remote-update-1/stock3-*.log $A/02-vcpu-time-remote-update-1/serial3-*.log $A/02-vcpu-time-remote-update-1/patched2-*.log $A/02-vcpu-time-remote-update-1/serial2-vcpu-time-*.log
c 03-gnttab-eperm-1 $A/03-gnttab-eperm-1/* $B/proof-gnttab/*
T=$O/test-code; mkdir -p $T/xtf $T/helpers $T/scripts
for t in xke2e-vpic-race xke2e-vpic-race2 xke2e-vcpu-time-race xke2e-vcpu-time-uaf xke2e-mtrr-save xke2e-gnttab-eperm; do mkdir -p $T/xtf/$t; cp $R/XK-e2e/xtf/tests/$t/{main.c,Makefile,info.json} $T/xtf/$t/; [ -f $R/XK-e2e/xtf/tests/$t/extra.cfg.in ] && cp $R/XK-e2e/xtf/tests/$t/extra.cfg.in $T/xtf/$t/ || true; done
cp $R/XK-e2e/scripts/tests/{hypfs_race.c,vchan_eagain_driver.c,qmp_early_server.py,rmrr_asan.c,mtrr_dump.c} $T/helpers/
for s in vm_ctl.sh run_vtd_e2e.sh fix_and_rerun_vtd.sh patch_qemu_4frcd.py run_w1rel_live.sh finish_w1rel_all.sh w_mtrr.sh w_hypfs2.sh w_vchan5.sh w_time2.sh w_time3.sh w_gnttab.sh w_vpic2.sh; do cp $R/XK-e2e/scripts/$s $T/scripts/; done
cp $B/scripts/{vpic_stock.sh,time_uaf.sh,xtf_run.sh,vtd_reg.sh} $T/scripts/
rm -f $O/01-vpic-poll-lock-1/vpic5_lab*; cp $B/README.publish.md $O/README.md
# scrub
find "$O" -type f \( -name "*.log" -o -name "*.sh" -o -name "*.py" -o -name "*.c" -o -name "*.md" -o -name "*.diff" \) -print0 | xargs -0 sed -i -e "s/ubuntu@us-west-2\.compute\.internal/builder@build-host/g" -e "s#/srv/qubes-lab/runs/completion-20261212/XK-e2e2#<lane2>#g" -e "s#/srv/qubes-lab/runs/completion-20261212/XK-e2e#<lane>#g" -e "s/ip-172-31-[0-9]*-[0-9]*/<lab-host>/g" -e "s/qubes-lab1/<other-vm>/g"
grep -rlE "us-west|compute.internal|172\.31\.|/srv/qubes-lab|amazonaws" "$O" || echo "scrub clean"
du -sh "$O"

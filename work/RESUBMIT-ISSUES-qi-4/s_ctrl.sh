#!/bin/bash
cd /srv/qubes-lab/repos
echo "== agent ctrl vchan init"; git -C qubes-core-qrexec show 205db68abd6d89dff1bc03bce8ce0c88749b7248:agent/qrexec-agent.c | grep -n -E "libvchan_server_init|ctrl_vchan = " | head
echo "== agent recv exec params"; git -C qubes-core-qrexec show 205db68abd6d89dff1bc03bce8ce0c88749b7248:agent/qrexec-agent.c | sed -n 596,612p | nl -ba -v 596
echo "== daemon send exec cmdline"; git -C qubes-core-qrexec show 205db68abd6d89dff1bc03bce8ce0c88749b7248:daemon/qrexec-daemon.c | sed -n 668,686p | nl -ba -v 668
echo "== agent send trigger (client side)"; git -C qubes-core-qrexec show 205db68abd6d89dff1bc03bce8ce0c88749b7248:agent/qrexec-agent.c | grep -n -E "libvchan_send\(ctrl_vchan" | head
echo "== qvm-run: VMShell via stdin"; ls /srv/qubes-lab/repos | grep -c admin-client; git -C qubes-core-admin-client grep -n -E "qubes.VMShell|qubes.VMExec|prepare_input_for_vmshell|prefix_data" origin/main -- qubesadmin/tools/qvm_run.py | head -14

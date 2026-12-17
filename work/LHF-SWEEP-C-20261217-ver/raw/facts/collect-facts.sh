
set -u
cd /srv/qubes-lab/repos
run() { echo; echo "\$ $*"; eval "$@" 2>&1; }
echo "host: $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
run 'for r in qubes-vmm-xen-stubdom-legacy qubes-dummy-psu qubes-core-agent-windows qubes-core-qrexec qubes-gui-daemon qubes-windows-utils qubes-core-qubesdb; do echo "$r HEAD=$(git -C $r rev-parse --short=12 HEAD) origin=$(git -C $r rev-parse --short=12 $(git -C $r symbolic-ref -q --short refs/remotes/origin/HEAD || echo origin/main))"; done'
echo; echo "=== lead 1: which releases build the legacy stubdomain"
run 'grep -n -i stubdom qubes-builderv2/example-configs/qubes-os-r4.2.yml qubes-builderv2/example-configs/qubes-os-r4.3.yml qubes-builderv2/example-configs/qubes-os-main.yml'
run 'git -C qubes-vmm-xen-stubdom-legacy branch -r'
run 'sed -n 194,203p qubes-core-admin/templates/libvirt/xen.xml'
echo; echo "=== lead 2: who serves qubes.PowerSupply"
run 'grep -n -B2 -A2 "dummy-psu" qubes-mgmt-salt-dom0-virtual-machines/qvm/sys-gui.sls | head -30'
run 'grep -n "PowerSupply" qubes-mgmt-salt-dom0-virtual-machines/qvm/template-gui.jinja'
run 'grep -n "qrexec-client-vm\|@default" qubes-dummy-psu/receiver/qubes-psu-client.c'
echo; echo "=== lead 3: who sets the file-receiver byte limit"
run 'grep -rn "SetSizeLimit\|g_bytesLimit" qubes-core-agent-windows qubes-windows-utils'
echo; echo "=== lead 4: default policy for qubes.GetImageRGBA, buffer size"
run 'grep -n "GetImageRGBA" qubes-core-admin/qubes-rpc-policy/90-default.policy'
run 'grep -n "CONVERT_MAX_BUFFER" qubes-windows-utils/include/utf8-conv.h; grep -n "g_BufferW = " qubes-windows-utils/src/utf8-conv.c'
echo; echo "=== lead 5: callers"
run 'grep -rn "load_service_config\s*(" --include=*.c --include=*.h --include=*.rs --include=*.py . | grep -v "load_service_config_v2\|load_service_config_raw"'
run 'grep -rn "qubesd_call\|qrexec_execute_vm(" qubes-core-qrexec/daemon/*.c | grep -v "^.*://"'
run 'for t in v4.3.15 HEAD; do echo "## $t"; git -C qubes-core-qrexec show $t:libqrexec/ioall.c | grep -n -e "    close(fd);" -e "close(sock);" -e "qubes_read_all_to_malloc(sock"; done'
echo; echo "=== lead 7: handler lookup order"
run 'grep -n "PRIVATE_VOLUME_ROOT\|QREXEC_RPC_HANDLER_DIR" qubes-core-agent-windows/src/qrexec-agent/qrexec-agent.h'
run 'grep -n "PathQuoteSpaces\|GetRpcFile(serviceFilePath, QREXEC_RPC_HANDLER_DIR" qubes-core-agent-windows/src/qrexec-agent/qrexec-agent.c'
run 'cat -A qubes-core-agent-windows/src/qubes-rpc-services/qubes.Filecopy'

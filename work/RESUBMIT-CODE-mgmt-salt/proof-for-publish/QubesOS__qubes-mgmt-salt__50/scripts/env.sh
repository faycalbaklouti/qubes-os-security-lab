#!/bin/bash
. "$(dirname "$0")/lib.sh"
echo "=== ENVIRONMENT ==="
hdr
run_cmd "cat /etc/qubes-release; uname -r; xl info xen_version"
run_cmd "cat /sys/kernel/mm/ksm/run"
pkgs
run_cmd "rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH} sha256header=%{SHA256HEADER}\n' qubes-mgmt-salt-admin-tools; rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH} sha256header=%{SHA256HEADER}\n' $STOCK; rpm -K $STOCK"
run_cmd "sha256sum $L/rpms/*.rpm $STOCK"
run_cmd "qubes-prefs management_dispvm; qubes-prefs default_dispvm; qubes-prefs default_template"
run_cmd "python3 -c 'import qrexec; print(qrexec.RUNTIME_POLICY_PATH)'"
echo SCRIPT_DONE env

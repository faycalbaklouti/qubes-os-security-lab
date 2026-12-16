set -u
echo "== $(date -u +%FT%TZ) setup for the guivm/audiovm tag test; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
cat > /etc/qubes/policy.d/30-test-guivm.policy <<'EOF'
admin.vm.List  *  test-gui  @tag:guivm-test-gui  allow target=dom0
EOF
echo "--- /etc/qubes/policy.d/30-test-guivm.policy"; cat /etc/qubes/policy.d/30-test-guivm.policy
qubes-policy-lint /etc/qubes/policy.d/30-test-guivm.policy; echo "qubes-policy-lint rc=$?"
qvm-run --pass-io --no-gui test-gui 'cat > /home/user/call.sh; chmod +x /home/user/call.sh' <<'EOF'
#!/bin/bash
out=$(qrexec-client-vm "$1" "$2" </dev/null 2>&1 | tr '\000' '|'; echo " [exit ${PIPESTATUS[0]}]")
echo "$out"
EOF
qvm-prefs test-gui guivm dom0
echo "system defaults: default_guivm=$(qubes-prefs default_guivm) default_audiovm=$(qubes-prefs default_audiovm); test-gui: guivm=$(qvm-prefs test-gui guivm) state=$(qvm-ls --raw-data --fields state test-gui)"
echo "test-dvm: template_for_dispvms=$(qvm-prefs test-dvm template_for_dispvms) class=$(qvm-ls --raw-data --fields class test-dvm)"

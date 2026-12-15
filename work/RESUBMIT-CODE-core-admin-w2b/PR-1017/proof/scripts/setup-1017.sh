set -u
echo "== $(date -u +%FT%TZ) setup for the CheckWithTemplate test; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
qvm-features fedora-44-xfce test-public from-active-template
qvm-features fedora-44-xfce test-secret secret-from-active-template
qvm-features debian-13-xfce test-public from-deferred-template
qvm-features debian-13-xfce test-secret secret-from-deferred-template
echo "test-app is $(qvm-ls --raw-data --fields state test-app): template=$(qvm-prefs test-app template) active_template=$(qvm-prefs test-app active_template)"
qvm-prefs test-app template debian-13-xfce; echo "qvm-prefs test-app template debian-13-xfce: rc=$?"
echo "test-app is $(qvm-ls --raw-data --fields state test-app): template=$(qvm-prefs test-app template) active_template=$(qvm-prefs test-app active_template)"
cat > /etc/qubes/policy.d/30-test-feature.policy <<'EOF'
admin.vm.feature.CheckWithTemplate            +test-secret           test-mgmt  test-app  deny
admin.vm.feature.CheckWithTemplate            +test-secret+deferred  test-mgmt  test-app  deny
admin.vm.feature.CheckWithTemplate            *                      test-mgmt  test-app  allow target=dom0
admin.vm.feature.CheckWithTemplateAndAdminVM  +test-secret           test-mgmt  test-app  deny
admin.vm.feature.CheckWithTemplateAndAdminVM  +test-secret+deferred  test-mgmt  test-app  deny
admin.vm.feature.CheckWithTemplateAndAdminVM  *                      test-mgmt  test-app  allow target=dom0
EOF
echo "--- /etc/qubes/policy.d/30-test-feature.policy"; cat /etc/qubes/policy.d/30-test-feature.policy
qubes-policy-lint /etc/qubes/policy.d/30-test-feature.policy; echo "qubes-policy-lint rc=$?"
qvm-run --pass-io --no-gui test-mgmt 'cat > /home/user/call.sh; chmod +x /home/user/call.sh' <<'EOF'
#!/bin/bash
out=$(qrexec-client-vm "$1" "$2" </dev/null 2>&1 | tr '\000' '|'; echo " [exit ${PIPESTATUS[0]}]")
echo "$out"
EOF
echo "--- /home/user/call.sh in test-mgmt"; qvm-run --pass-io --no-gui test-mgmt 'cat /home/user/call.sh' </dev/null

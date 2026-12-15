#!/bin/bash
# H02-03 and H02-04 live checks that need no dialog. Run in dom0 after setup.
. /root/adv20/run/poc-lib.sh
header

echo "== H02-03: @dispvm:... tokens in the source column"
grep -n 'h0203' /etc/qubes/policy.d/30-adv20.policy | sed 's/^/  policy: /'
qubes-policy-lint /etc/qubes/policy.d/30-adv20.policy
echo "  qubes-policy-lint exit code $?"
qvm-start --skip-if-running a20-disp1
echo "  a20-disp1: klass=$(qvm-prefs a20-disp1 klass) template=$(qvm-prefs a20-disp1 template)"
echo "  a20-dvm tags: $(qvm-tags a20-dvm list | tr '\n' ' ')"
echo
run_case H0203-deny-by-template a20-disp1 "qrexec-client-vm a20-vault test.Where+h0203deny"
run_case H0203-deny-by-tag a20-disp1 "qrexec-client-vm a20-vault test.Where+h0203tag"
run_case H0203-allow-by-template a20-disp1 "qrexec-client-vm @default test.Where+h0203allow"
run_case H0203-control-literal-name a20-disp1 "qrexec-client-vm a20-vault test.Where+h0203ctl"
mark H0203-unnamed-disposable
echo "### H0203-unnamed-disposable"
echo "  [dom0]\$ qvm-run --dispvm=a20-dvm 'hostname; qrexec-client-vm a20-vault test.Where+h0203deny'"
qvm-run -q -p --no-gui --dispvm=a20-dvm 'hostname; qrexec-client-vm a20-vault test.Where+h0203deny; echo "exit code $?"' < /dev/null 2>&1 | sed 's/^/    /'
show_logs H0203-unnamed-disposable

echo "== H02-04 (a): deny rule that names the disposable template by UUID"
grep -n 'h0204a' /etc/qubes/policy.d/30-adv20.policy | sed 's/^/  policy: /'
echo "  a20-work default_dispvm=$(qvm-prefs a20-work default_dispvm), a20-dvm uuid=$(qvm-prefs a20-dvm uuid)"
echo
run_case H0204a-uuid-deny-default-dispvm a20-work "qrexec-client-vm @dispvm test.Where+h0204a"
run_case H0204a-uuid-deny-named-dispvm a20-work "qrexec-client-vm @dispvm:a20-dvm test.Where+h0204a"
run_case H0204a-control-name-deny a20-work "qrexec-client-vm @dispvm test.Where+h0204actl"

echo "== H02-04 (b): what direct calls get, and which targets the ask rule offers"
grep -n 'h0204b' /etc/qubes/policy.d/30-adv20.policy | sed 's/^/  policy: /'
echo
run_case H0204b1-direct-named-dispvm a20-work "qrexec-client-vm @dispvm:a20-dvm test.Where+h0204b1"
run_case H0204b1-direct-default-dispvm a20-work "qrexec-client-vm @dispvm test.Where+h0204b1"
run_case H0204b2-direct-default-dispvm a20-work "qrexec-client-vm @dispvm test.Where+h0204b2"
run_case H0204b3-direct-dom0 a20-work "qrexec-client-vm dom0 test.WhoAmI+h0204b3"
echo "### targets offered by the ask rule (installed parser, live system info, installed policy)"
python3 /root/adv20/run/ask-targets.py

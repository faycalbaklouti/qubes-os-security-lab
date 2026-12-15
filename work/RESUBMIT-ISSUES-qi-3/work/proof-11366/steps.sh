set -u
r() { printf '$ %s\n' "$1"; eval "$1" < /dev/null; rc=$?; [ $rc -eq 0 ] || printf '[rc=%d]\n' $rc; }
P=/etc/qubes/policy.d/30-gpg2-test.policy
cleanup() { rm -f "$P"; for q in gpg-client gpg-server; do if qvm-check -q "$q" 2>/dev/null; then qvm-shutdown -q --wait --timeout 120 "$q" 2>/dev/null || qvm-kill "$q" 2>/dev/null; qvm-remove -q -f "$q"; fi; done; rm -rf /tmp/gpg-test; }
trap cleanup EXIT
if [ -e "$P" ]; then echo "POLICY FILE EXISTS"; trap - EXIT; exit 9; fi
for q in gpg-server gpg-client; do if qvm-check -q "$q" 2>/dev/null; then echo "NAME IN USE: $q"; trap - EXIT; exit 9; fi; done
echo "# $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
r 'cat /etc/qubes-release'
r 'rpm -q qubes-core-dom0 qubes-core-qrexec-dom0'
echo
echo "# Two qubes. The five settings after each qvm-create are what this virtual test machine needs to start qubes."
for q in gpg-server gpg-client; do
  r "qvm-create --class AppVM --template fedora-44-xfce --label red $q"
  r "qvm-prefs $q guivm ''"
  r "qvm-prefs $q memory 600"
  r "qvm-prefs $q maxmem 1000"
  r "qvm-prefs $q qrexec_timeout 1200"
  r "qvm-prefs $q kernelopts 'swiotlb=2048 xen_scrub_pages=0'"
done
r 'qvm-start gpg-server gpg-client'
echo
echo "# Server: split-gpg2 from the Qubes repository, then the test key, the configuration and the logging prompt programs"
r "qvm-run -q -p -u root gpg-server 'timeout 900 dnf -y -q install split-gpg2 > /tmp/dnf.log 2>&1; echo dnf exit status: \$?; rpm -q split-gpg2 gnupg2'"
r "qvm-run -q -p gpg-server 'cat > server-setup.sh' < /tmp/gpg-test/server-setup.sh"
r "qvm-run -q -p gpg-server 'bash server-setup.sh'"
r "qvm-run -q -p gpg-server 'cat .config/qubes-split-gpg2/qubes-split-gpg2.conf'"
echo
echo "# dom0: policy for the test"
r "echo 'qubes.Gpg2 * gpg-client gpg-server allow' > $P"
echo
echo "# Client: the two files that the probe reads, then the probe"
r "qvm-run -q -p gpg-server 'cat keys-colons.txt' | qvm-run -q -p gpg-client 'cat > keys-colons.txt'"
r "qvm-run -q -p gpg-server 'cat sign-subkey.pub' | qvm-run -q -p gpg-client 'cat > sign-subkey.pub'"
r "qvm-run -q -p gpg-client 'cat > probe.py' < /tmp/gpg-test/probe.py"
r "qvm-run -q -p gpg-client 'python3 -u probe.py gpg-server keys-colons.txt sign-subkey.pub 2>&1'"
echo
echo "# Server: every prompt that split-gpg2 asked for or announced during the two requests"
r "qvm-run -q -p gpg-server 'cat prompts.log'"
echo
echo "# Clean-up"
r "rm -f $P"
r 'qvm-shutdown -q --wait --timeout 120 gpg-client gpg-server'
r 'qvm-remove -q -f gpg-client gpg-server'
trap - EXIT
rm -rf /tmp/gpg-test
r "qvm-ls --raw-list | grep -c '^gpg-'"
r "ls /etc/qubes/policy.d/ | grep -c gpg2-test"
echo "# $(date -u +%FT%TZ) end"

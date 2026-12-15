set -u
cd /w/policy-arms
run() { echo "## $1"; shift; PYTHONPATH=/w/qubes-core-qrexec python3 policy_eval.py "$@" 2>&1; }
for arm in main change reverted; do
  echo "##### arm: $arm ($(sha256sum $arm.policy | cut -c1-16))"
  run "no other policy file" $arm.policy
  run "late wildcard allow for the service" $arm.policy '95-test.policy=qubes.ConnectUDP * @anyvm @anyvm allow'
  run "late wildcard allow for every service" $arm.policy '95-test.policy=* * @anyvm @anyvm allow'
  run "the example lines of the file itself, as they stand" --examples $arm.policy
  run "earlier allow naming the target, and a late wildcard" $arm.policy '30-test.policy=qubes.ConnectUDP +53 client server allow' '95-test.policy=qubes.ConnectUDP * @anyvm @anyvm allow'
  run "late rule that names dom0" $arm.policy '95-test.policy=qubes.ConnectUDP * @anyvm dom0 allow'
done

# RESPONSES to council round 2 (shape, tree 53846974a860c2f3c4b9c78977c24376f659f723), PERF-QUBESD-START-MORE-sortkey

Critic: openai/gpt-6.3-astra. VERDICT: shrink, 1 blocking point.

## Blocking
1. "Removing QubesVM.__lt__ removes the file's only use of qubes.vm.adminvm; the import now leaves an unnecessary
   circular dependency": accepted, fixed in the fix commit (outcome a): `import qubes.vm.adminvm` deleted from
   qubes/vm/qubesvm.py. I had kept it because six modules use qubes.vm.adminvm without importing it; in qubesd
   qubes.app imports it directly before any extension loads, and the tests get it through qubes.tests and
   qubes.api.admin, which the full unit suite on the new tree checks. git diff --shortstat origin/main: 7 files
   changed, 68 insertions(+), 28 deletions(-) before, 68 insertions(+), 29 deletions(-) after. New tree cd15dcee21f5c88c4714e8beb0e838685f9c7f4d
   (head 94482949, fix 31cad7d5). The RPM is rebuilt from this head for the functional checks in the lab.

## Non-blocking
- Smallest fix, ownership, reuse, tests and behaviour (RemoteVM order; no assert for two AdminVM objects, which
  add() can't hold): agree; nothing to change.
- Verification (the three-arm log was incomplete when read): the three arms ran again on the new tree
  (logs/three-arms-sk4.log) together with the full unit suite and lint.

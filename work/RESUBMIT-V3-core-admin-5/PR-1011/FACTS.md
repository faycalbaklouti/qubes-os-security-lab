# Facts: QubesOS/qubes-core-admin#1011 (revision)

Written by Claude Opus 5.5 on 16 Dec 2026 from the final diff (`final.diff`), the published proof page and the
earlier lane's records. Title: "Refuse to start a qube with an IP in use on its netvm [bug:low]" (the fix
commit's subject). In prose say "net qube"; `netvm` only for the property.

## What breaks (visible)

- Starting a second qube with the same IP address on the same net qube replaces the firewall rules for that
  address. The net qube keeps those rules in QubesDB by IP address, so the running qube loses the rules the user
  set for it.
- Typical case: a clone keeps the original's manually set IP. On the issue, marmarek said the same IP on several
  qubes "should be okay, as long as they are not running at the same time".
- Reported in QubesOS/qubes-issues#11365. 4.3 is affected.

## Change (visible)

- qubesd refuses to start a qube while another qube on the same net qube that isn't halted has one of its IP
  addresses (IPv4 or IPv6), with "IP address already in use on <net qube>". One `domain-pre-start` handler in
  the network mixin, the place where other start refusals live.
- Halted qubes may still share an address, and a clone still copies a manually set IP.
- Limits, visible, one sentence each:
  - This also prevents a second disposable from using the same manually set IP, including the refill of a
    preloaded disposable, while one runs.
  - The check runs at start only: two qubes started at the same moment can both pass, and a later change of a
    running qube's IP or net qube isn't checked.

## Commits (for the reader who asks)

- `Refuse to start a qube with an IP in use on its netvm` (`qubes/vm/mix/net.py`, +22, `Fixes` line), then
  `tests: start a qube with an IP address in use` (one test in `TC_00_NetVMMixin`, +23). The test needs the fix,
  so it comes second.

## Testing and verification (bold spoiler: three to five plain sentences)

- Live on a bare-metal Qubes OS 4.3.2 machine: the signed `qubes-core-dom0` 4.3.53, then 4.3.53 rebuilt with the
  change as an RPM, then the signed package again. The package was built from an earlier commit whose handler
  differs only by a deleted comment (same `ast.dump`; the equivalence log is on the proof page). A build of main
  didn't run live: qubesd from main doesn't keep running on the libvirt of 4.3.2. Main is covered by the unit test
  and CI's commands.
- With the signed package the clone of a running qube starts, the rule for the shared address becomes the
  clone's `accept`, and the clone's ping gets a reply. With the change the start is refused and the rule stays
  `drop`. The signed package again behaves like the first run.
- Normal use still works: the clone starts once the original is halted, a clone with an automatic IP runs beside
  the original, the same IP behind another net qube runs at the same time, and a refused start leaves the volume
  revisions unchanged. On 4.3.53 a refused disposable stays behind as a halted qube, and a refused preload refill
  stays in the preload list, as with any failed disposable start there.
- The unit test fails on main's code, passes with the fix, and fails again with it reverted. On each commit,
  black, pylint and mypy exit 0 and `qubes/tests/vm/mix/net.py` with `qubes/tests/vm/qubesvm.py` pass (117 on the
  fix commit as on main, 118 with the test). The full `./run-tests` has the same 14 failures and 36 errors on
  main and on the branch, all storage tests the container can't run.
- Proof page with full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/acbd96320e9abef4644c2d9bc958a6499a45b08c/proofs/QubesOS__qubes-core-admin__1011-revision/README.md
  (the page names the earlier single commit `1f6843f5`; the final branch has the same tree, `1639582a`).

## Decisive lines (one plain fold per run; only these lines)

Signed 4.3.53:

```
$ qvm-start work-clone
qvm-start exit code: 0
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=accept
from work-clone: ping 10.137.0.16: reply
```

4.3.53 with the change:

```
$ qvm-start work-clone
Error: IP address already in use on test-fw
qvm-start exit code: 1
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
```

Signed 4.3.53 again: the clone starts and the rule becomes `accept` (`logs/run-reverted.log`).

Unit test with main's code:

```
E       AssertionError: QubesVMError not raised
FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
```

## Trailer (last lines)

```
Fixes QubesOS/qubes-issues#11365

Written with AI assistance: AI models found the bug, wrote the patch and this text and ran the tests on a bare-metal Qubes OS 4.3.2 machine, with no check by hand.
```

## Not in the text

The old head's design, our 11 Dec comment (its correction is a separate text), the council, lane history, KSM.

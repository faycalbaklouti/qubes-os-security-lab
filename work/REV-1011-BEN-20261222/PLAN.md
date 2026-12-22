# PLAN: answer ben-grande's review on QubesOS/qubes-core-admin#1011

skills loaded: qubes-code-quality, qubes-description-quality, qubes-maintainer-review, qubes-submission-council, clear-human-communication 2026-12-22T15:10Z
guide read: qubes-core-admin 2026-12-22T15:10Z
writer: Claude Opus 5.5 (code and text)

## Problem

The refusal message "IP address already in use on <netvm>" can be read as the net qube's own IP being taken
(ben-grande, review comment r5008021134 on `qubes/vm/mix/net.py:783`). He asks for "IP address already in use by a
qube connected to {netvm}", no name of the other qube (no information leak), and a hint to run
`qvm-ls --prefs ip=<addr>` in the interface qube, with `ip`/`ip6` and the address filled in.

## Asked for / not asked for (C6.3)

Asked: (1) the wording "by a qube connected to <netvm>"; (2) a hint with the dynamic `qvm-ls --prefs ip=` or `ip6=`
command and the address; (3) say to run it in the interface qube; (4) keep the other qube's name out.
Not asked: any change to when the check fires, which qubes it skips, the event, or the tests' scenarios.

## Facts checked

- `qvm-ls --prefs KEY=VALUE` keeps qubes where `str(getattr(qube, KEY)) == VALUE` (qubes-core-admin-client
  `qubesadmin/tools/qvm_ls.py:751-765`, present in 4.3.36 on Qubes OS 4.3.2). `str(IPv4Address)` and
  `str(IPv6Address)` (compressed form) are what the Admin API returns for `ip`/`ip6`, so `{!s}` of the address
  matches verbatim.
- A qube with a netvm is networked, so its `ip` is never None (`_default_ip`); `ip6` is None unless IPv6 is on.
  So `vm.ip == self.ip` inside the loop means the IPv4 address collided; otherwise it was `ip6`.

## Options

A. Keep the existing loop and condition. When it matches, pick `prop = "ip" if vm.ip == self.ip else "ip6"` and
   format Ben's sentence plus "To find it, run 'qvm-ls --prefs {prop}={addr}' in the interface qube."
   About 6 changed non-test lines. Prefers `ip` when both addresses collide (a clone keeps both).
B. Rewrite the loop as `for prop in ("ip", "ip6")` comparing `getattr(self, prop)` with `getattr(vm, prop)`.
   Same result, but rewrites the reviewed condition and the order that calls `is_halted()` last; a larger diff
   for no behaviour gain.
C. Add `--running` (or a NETVM filter) to the suggested command so only the conflicting qube is listed.
   Ben gave the plain command; the extra flag is a change he didn't ask for, and a paused or transient qube is
   "not halted" but not `--running`, so the flag could hide the qube that blocks the start.

Maintainers' preference: A. Ben wrote the exact sentence and command (review r5008021134); the guide says copy
the file's idiom (`.format()` with `{!s}`, as the current message and `_setter_netvm` use) and keep revisions to
what was asked (C6.3, C6.4). Wording: Ben's "interface qube", as he wrote it.

## Tests (own commit, after the fix; C4.7)

In the existing `test_190_start_with_ip_in_use`: catch the exception in the IPv4 and IPv6 cases and assert the
message contains `qvm-ls --prefs ip=<vm.ip>` and `qvm-ls --prefs ip6=abcd:efff::1` respectively, and does not
contain the other qube's name. No new test method or fixture. Not pinning the whole sentence (prose).

## Commits

Squash into the two existing commits (C5.2): the fix commit gets the new message and one body sentence; the test
commit gets the new assertions and one body sentence. Author faycalbaklouti noreply, no Co-authored-by.

## Verification

- `./run-tests qubes/tests/vm/mix/net.py` on each commit; three arms for the new asserts (old message fails,
  new passes); black -l80, pylint, mypy as CI runs them.
- Bare-metal Qubes OS 4.3.2 (perf3bm, KSM off): rebuild qubes-core-dom0 4.3.53 plus the revised fix commit with
  the earlier proof's build script, swap under /root/e2e/LOCK, start a clone with the original's IPv4 (then a pair
  sharing only a manual IPv6) on a test net qube, read the error, run the printed `qvm-ls` command verbatim in dom0
  and check it lists the running qube; swap back, `rpm -V` clean, remove test qubes.

## Texts

Inline reply to r5008021134 (one or two sentences: done, with the new message); PR body regenerated from the
final diff (the quoted error changes); proof README for the revision run.

## Decision

(filled after round 1)

# QI-fix: make qubes-issues#11378 and #11387 match their evidence (12 Dec)

## #11378 (policy.RegisterArgument)
- Container (Fedora 41 + 44) with `/run/qubes/policy.d` present: the new test fails on `main` af105736 at the
  token check (`DID NOT RAISE`, after `u2f.Authenticate+injected ... argument allowed`); PR #262 head b63afa9a
  passes (11 passed). Calling main's real script: `+` in the service name, `*` and empty service are written and
  the policy stops parsing (PolicySyntaxError); PR refuses all.
- Live, bare-metal Qubes 4.3.2 (KSM off): a qube registers through real qrexec; stock 4.3.15 creates
  `60-registered-arguments.policy` as `-rw------- user:user` (qrexec-daemon umask 0077), PR as `-rw-rw-r-- user:qubes`.
  Stock file restored (rpm -V: mtime only), qubes and policy removed.
- Claim to correct: "malformed token containing spaces/newlines" (never shown; qrexec restricts argument
  characters). Claim to strengthen: 0600 is the default on a real dom0, not only under a restrictive umask.
  Not live-tested: bad tokens (would break the shared host's policy); reachability needs a non-default policy rule.
- Proof: tracker 474110a proofs/QubesOS__qubes-issues__11378/README.md. Planned edit: planned/11378.md.

## #11387 (qubes-gentoo ebuild part)
- Live, bare-metal Qubes 4.3.2: official gentoo-minimal 4.2.0-202311241320 as NetVM, Fedora client with
  qvm-firewall allow-one rules, capture on the upstream qube.
- Stock: fails closed (vif-route-qubes missing, client vif DOWN, 0 packets). The body's "fails closed" is right;
  the harness label "FIREWALL FAIL-OPEN" is wrong.
- PR qubes-gentoo#41 head 6a364048 (built from its ebuild/eclass, installed as Gentoo binpkgs): still fails closed:
  vif-route-qubes exits 1 (no conntrack), qubes-firewall dies (no python-daemon).
- PR + conntrack-tools: FAILS OPEN (blocked 198.51.100.7: 3 ICMP + 4 TCP SYN leave the NetVM).
  PR + conntrack-tools + python-daemon: same as Fedora control (blocked rejected, allowed passes).
- NEEDS_ATTENTION for PR qubes-gentoo#41: add net-firewall/conntrack-tools and dev-python/python-daemon to the
  networking deps, then re-test (this lane did not change the PR).
- Proof: tracker 7ffcd65 proofs/QubesOS__qubes-issues__11387/README.md. Planned edit: planned/11387.md.

## Infra notes
- e2e1 aliases `e2e1-lab3-dom0`/`e2e1-dom0` reached three different dom0s around 12:20-12:40 UTC (boot ids
  33e4926b lab3, c9003412 lab2, 4e244aa6 = the L8 reboot-test VM). A first 11378 attempt ran partly on lab3 and
  partly on 4e244aa6; lab3 was restored by hand (stock script, policy files and qubes removed); the 4e244aa6 run's
  EXIT trap restores the stock script but its result is not used. Nested labs were too slow to boot qubes
  (900 s qrexec timeouts), so both live runs moved to the bare-metal host.
- Other lanes restarted qubesd on lab2, lab3 and the bare-metal host during runs; affected runs were repeated.

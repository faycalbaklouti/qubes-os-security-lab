# RESUBMIT-V3-core-agent-linux-2-PR-710 round 1 (plan): answers

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. One valid critique (GPT 6.3 Astra, blocks submission, 5 blocking
points). The critic chose A for the runtime behaviour, with the smaller test.

## BLOCKING

1. C drops the tunnel-reply behaviour that the linked issue already states. **Accepted: A.** QubesOS/qubes-issues#11375
   (our own report, open, no maintainer answer) says replies to IPv6 connections the qube opens itself keep working.
   Changing that in a PR revision without a maintainer's decision would contradict the issue the PR fixes. The
   established/related line stays; the body names it as the one behaviour that differs from the pre-nftables
   ruleset, so a maintainer can ask for strict blocking.
2. Dropping the table cleanup. **Accepted: A.** The cleanup stays (`table ip6 qbs-filter {}` then `delete table ip6
   qbs-filter` in qubes-ipv6.nft, idempotent). The end-to-end run adds the transition: a net qube booted with IPv6
   off, then IPv6 on and `qubes-iptables` run again; `qbs-filter` must be gone.
3. A PATH-only test can't run on its own. **Accepted.** The test copies network/qubes-iptables to a temporary
   directory with the two absolute paths redirected (`/sbin/$IPTABLES` and `IPTABLES_DATA_DIR`), stubs `nft` and
   `qubesdb-read`, shares the setup across the three cases (no keys, address only, gateway only) and asserts the
   ordered file names. Three arms recorded.
4. The proof plan. **Mostly accepted.** main is still 573c5c05. The series is built as RPMs (v4.3.48 plus the fix
   commit, the script and both rule files are byte-identical on v4.3.48, release4.3 and main) and installed in a
   throwaway fedora-44-xfce template on bare-metal Qubes OS 4.3.2. Repeated: the Router Advertisement comparison
   (address and route), client IPv4 through the net qube, a net qube with IPv6 on, rules added to both custom chains
   with IPv6 off, an IPv6 reply from inside the qube (a veth into a namespace, standing in for a tunnel), and the
   transition of point 2. `./run-tests` and shellcheck on main and on each commit. Not added: a Debian package run
   (same script and rule files; recorded as not covered).
5. One fold. **Accepted**: bold fold first, then plain folds for before, after, regression and unit/CI.

## NON-BLOCKING

- Keep the comparison in `start()` with the existing idiom: yes, one word changes.
- Both reserved chains with a comment saying they are declared so user rules can be added: yes.
- Test commit after the fix with its %files entry: yes. The ratio remark is dropped.
- Wording of the symptom and the cause: taken into FACTS.md.

## Decision

A, written again here: one word in qubes-iptables, the established/related line and the two reserved chains in
qubes-ipv6-disabled.nft, the cleanup in qubes-ipv6.nft; a separate test commit. Text option 1 with folds per run.

# RESUBMIT-V3-core-agent-linux-2-PR-710 round 2 (patch): answers

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. One valid critique (GPT 6.3 Astra, blocks submission, 2 blocking
points). `git diff --shortstat` against main: before 5 files changed, 62 insertions(+), 1 deletion(-); after 5 files
changed, 63 insertions(+), 1 deletion(-) (the test passes the keys through the environment; outcome (a)).

## BLOCKING

1. The test puts the temporary directory into shell source unquoted. **Accepted, fixed.** The script runs with
   `cwd=tmpdir`; the substitutions are `IPTABLES_DATA_DIR=.` and `./nft`; the nft stub appends to `loaded` in the
   working directory; the keys reach the qubesdb-read stub through an environment variable; the result is read with
   `splitlines()`. Three arms again: the test alone on main fails test_00 only; the fix alone passes 35; the series 38.
2. The live run of the revised series. **Accepted.** Run in this lane on bare-metal Qubes OS 4.3.2 before the shape
   round, on RPMs from v4.3.48 plus the fix commit (the three runtime files have the same blobs as on main): the
   Router Advertisement comparison (address and default route) on the official package, a control rebuild and the
   patched package; client IPv4 through the net qube; a net qube with IPv6 on; rules added to both custom chains with
   IPv6 off; an IPv6 reply over a point-to-point tunnel inside the net qube; loading the enabled rules after the
   disabled ones. Debian not run (stated).

## NON-BLOCKING

- Selector in `start()` with the existing idiom: kept.
- The established/related exception: kept, described in the message as keeping replies for connections the qube opens
  itself, not as a restoration of the pre-nftables rules.
- Comment on the reserved chains: now "This ruleset doesn't jump to them."
- Cleanup: described as removing the disabled filter so its drop policy no longer applies.
- Commit 1 message: symptom first, the cause with the introducing commit, the three decisions in separate sentences.
- Commit 2: `tests:` prefix kept (used in this repository's test-only commits, see `git log -- qubesagent/test_*.py`);
  the body states the contract in two sentences.

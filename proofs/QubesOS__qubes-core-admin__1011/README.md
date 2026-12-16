# QubesOS/qubes-core-admin#1011: no two running qubes with one IP on a NetVM (live test)

**Result: the PR fixes the bug in a live Qubes OS 4.3.2 dom0.** A running qube with a manually set IP and the
single firewall rule `drop` was cloned with `qvm-clone` (which copies the IP), and the clone's firewall was set
to `accept`. With the stock package the clone started next to the original, and the NetVM's rules for that IP
became `accept`: the original qube's packets left the NetVM. With the PR the clone's start was refused, the
original kept `drop`, and the clone started normally (with `accept`) once the original was halted.

| Check (`e2e-l4-a11`: IP 10.137.0.250, rule `drop`, running; clone `e2e-l4-b11`: same IP, `accept`) | Stock 4.3.53 | With #1011 |
|---|---|---|
| `qvm-clone` of the running qube | rc=0 | rc=0 |
| `qvm-start` of the clone while the original runs | starts (both running with 10.137.0.250) | refused: `address 10.137.0.250 is already used by another running qube on e2e-l4-fws` |
| NetVM QubesDB `/qubes-firewall/10.137.0.250/` | `0000 = action=accept` | `0000 = action=drop` |
| Original qube pings out (3 sent) | 3 echo requests left the NetVM | 0 left |
| Regression: halt original, start clone | starts, `accept`, 3/3 | starts, `accept`, 3/3 |
| Regression: normal clone + start with automatic IPs | both start (.40, .41) | both start (.40, .41) |

## What was tested
- PR head tested: `a64b06faa969526518283c7f308504b3cb766ddb`, as a release4.3 backport (commit
  `369afb61b4fc96ace77a0f213d6ec84bee0448b9`): the runtime changes in `qubes/vm/mix/net.py` and `qubes/app.py`
  are identical to the PR head; the test file kept its 4.3 version (context conflict), see
  `backport-equivalence.txt`.
- Built as `qubes-core-dom0-4.3.53-1.l4pr1011.fc41.noarch.rpm`, installed with `rpm -Uvh`; signed stock
  `qubes-core-dom0-4.3.53-1.fc41` for the "before" run and restored afterwards (`logs/package-swaps.txt`).
- Environment: nested Qubes OS 4.3.2 lab on AWS (KVM; KSM on in the host, not relevant here), Xen 4.19.6,
  dom0 boot_id `7f0f933a`; NetVM `e2e-l4-fws` runs `qubes-firewall` (stock agent 4.3.48).
  Script: `logs/sadmin.sh` case `1011`. The refusal text is from the qubesd journal
  (`logs/qubesd-journal-pr1011-refusal.txt`); the test wrapper retried the refused start a few times, which is
  why it appears more than once.
- On the stock run the original qube's 3 echo requests left the NetVM but no reply came back to it (the
  replies for 10.137.0.250 went to the clone).

## Not covered
- Online `ip`/`netvm` changes on a running qube and the IPv6 path (unit tests only).
- `main` itself (needs a 4.4 dom0).

<!-- models: QubesOS/qubes-issues#11365 -->
## Models used for each step of QubesOS/qubes-issues#11365

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json: no session record of the finder) |
| verification | Claude Opus 5.5 and Gemini 4 Carbon (second-pass hostile review, 30 Nov, per attribution.json) |
| review | Claude Opus 5.5 (JQ-COMMENTS-20261214, earlier); this rework: plan council round 1 Gemini 4 Neon (GPT 6.3 Astra returned nothing), prose round 2 GPT 6.3 Astra, rounds 3 and 4 Gemini 4 Neon (round 4 clean) |
| text | Claude Opus 5.5 (prose_writer.py clean-context writer, then lane edits by Claude Opus 5.5), cuts by GPT 6.3 Astra (round 2) and Gemini 4 Neon (rounds 3 and 4); earlier versions Claude Opus 5.5 and Gemini 4 Carbon |
| kind judgement | unknown (original tag); kept [bug:low] by Claude Opus 5.5 in this lane, not disputed by the council critics |
<!-- /models: QubesOS/qubes-issues#11365 -->

# systemcheck: leftover sudoers rules let `user` read the full boot journal

Evidence for [Kicksecure/systemcheck#7](https://github.com/Kicksecure/systemcheck/issues/7). The proposed fix is [Kicksecure/systemcheck#8](https://github.com/Kicksecure/systemcheck/pull/8).

Where it ran: `systemcheck` 3:53.4-1 built as Debian packages from master `53be64f2` (base) and from the head of #8 (`e56b3410`), installed in a `whonix-workstation-18` qube on Qubes OS 4.3.2 (`sudo` 1.9.16p2-3+deb13u2, `privleap` 3:7.2-1).

## Who is affected

On a default Qubes-Whonix 18 install, `user-sysmaint-split` sets `/usr/bin/sudo` to mode `4750 root:sysmaint`, so `user` can't run `sudo` at all (exit 126 on both builds). The commands below were run as `user` with `/usr/bin/sudo` set to `4755` for the test.

## Results on master `53be64f2` ([`before-base.log`](before-base.log))

`etc/sudoers.d/systemcheck` has five rules for commands that systemcheck now runs through privleap. `sudo -l -U user` lists all five as `NOPASSWD`.

| `sudo -n` command | Result |
|---|---|
| `/usr/bin/journalctl --boot --no-pager` | ran as root, exit 0, printed the boot journal |
| `/usr/bin/journalctl --boot --no-pager --priority=0..4` | ran as root, exit 0 |
| `/usr/sbin/apparmor-info --boot` | ran as root, printed audit lines, then exited 1 on its own |
| `/usr/sbin/anondate --has-consensus` | ran as root, exited 4 (no Tor consensus in this qube) |
| `/usr/bin/dmesg ""` | `sudo: a password is required`: the rule allows `dmesg` with no arguments, and the test passed an empty-string argument, so this rule wasn't exercised |

## Results with #8 ([`after-head.log`](after-head.log))

The four commands that ran on master give `sudo: a password is required` (exit 1). `systemctl --no-pager --no-block status whonix-firewall`, which uses a rule that #8 keeps, still runs (exit 0).

## Files

Copied byte for byte from `proofs/Kicksecure__systemcheck__8/logs/` (13 Dec run). The README in that folder says all five removed commands returned exit 0 on the base build; the table above gives the exact results from the log.

<!-- models: Kicksecure/systemcheck#7 -->
## Models used for each step of Kicksecure/systemcheck#7

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (attribution.json) |
| verification | Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon (attribution.json; includes the Qubes-Whonix 18 run in the PR #8 proof) |
| review | review: earlier pre-posting review unknown (attribution.json); this rework: plan and prose critique by GPT 6.3 Astra (council.py), rounds 1-2 |
| text | original body: Gemini 4 Neon, edited by Claude Opus 5.5 (attribution.json); this rewrite: Claude Fable 5.1 (prose_writer.py, clean context; writer gate, Fable 5.2 access constrained) with factual and restoration edits by Claude Opus 5.5 (this lane), cut-only critique by GPT 6.3 Astra; proof README by Claude Opus 5.5 |
| kind judgement | unknown for the original tag (no record in attribution.json); [bug:low] kept unchanged in this rework by Claude Opus 5.5, not re-judged |
<!-- /models: Kicksecure/systemcheck#7 -->

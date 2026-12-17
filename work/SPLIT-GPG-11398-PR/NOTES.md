# SPLIT-GPG-11398-PR lane notes

Model of this lane: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, PI_MODEL=claude-opus-5-5), the writer gate's fallback while Fable 5.2 is constrained.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review 2026-12-17T01:11:57Z
guide read: qubes-app-linux-split-gpg 2026-12-17T01:12Z (references/repos/qubes-app-linux-split-gpg.md and families/apps.md)

## Duplicate search (2026-12-17 01:13Z)

- QubesOS/qubes-app-linux-split-gpg PRs (anonymous search, 1 call, 100 of 124 listed, newest first): none about `--trusted-key`, `--trust-model` or option filtering since #31 (sops, 2020); none by faycalbaklouti; no open PR.
- QubesOS/qubes-issues#11398 snapshot (taken 2026-12-17T00:35:51Z): `timelineItems` empty, no linked PR; one comment (DemiMarie, 14 Dec).
- Tracker docs/submissions.md: only the issue (#11398) for split-gpg v1.
- JUDGE-QUEUE items/claimed/done/held: no split-gpg v1 PR; EXP-U45 (qubes-ansible-collections split_gpg import ask) is a different repository and change.
Result: no duplicate.

## Base

upstream main 7cf73390709f547cfa5065d74b3c7849183d10ae (version 2.0.89), fetched 2026-12-17 01:14Z; same as the audited clone on the lab host.

## Owner note (C1.2)

1. Owner: `gpg_allowed_options[]` in `src/gpg-common.h`, enforced by `parse_options()` (`src/gpg-common.c`) in gpg-server, which runs in the backend qube; the client runs the same check first.
2. Existing helper: the allow-list itself; wrapper `case` arms that map or drop options (`--command-fd`, `--log-file`, `--sign-with`, `--quiet`).
3. Sibling entry points: `--always-trust` and `--trust-model always` are allowed and per request; `--command-fd` was removed the same way in 3c52800.
4. Places this patch will change: `src/gpg-common.h` (one line), `gpg-client-wrapper` (one arm out of the pass-through list, one new arm), `tests/splitgpg/tests.py` (own commit).

## Local GnuPG 2.4.4 checks (aws2, 2026-12-17 01:30Z, scratch/g.sh)

- `--trusted-key FPR -k` prints "key ... marked as ultimately trusted"; later plain `--verify` gives `TRUST_ULTIMATE 0 pgp` (twice), `--with-colons -k` validity `u`.
- `--always-trust --verify` prints GOODSIG and "WARNING: Using untrusted key!", no `TRUST_` line.
- Batch encryption to a key that isn't valid: exit 2 "Unusable public key"; with `--always-trust`: exit 0, validity stays `-`.
- sops main `pgp/keysource.go`: encrypt args `--no-default-recipient --yes --encrypt -a -r FPR --trusted-key <last 16 hex> --no-encrypt-to`; decrypt args `-d`.

## Lab availability (2026-12-17 01:20Z)

aws3, aws4, e2e1 (and their standing labs) time out on ssh; perf2bm and perf3bm (bare metal 4.3.2, KSM off) answer, both LOCKs free. Re-checked 01:53Z: still timing out. Both bare-metal dom0s have no net qube (`qubes-prefs default_netvm` empty), so `SplitGPGBase.setUp()`'s `enable_network()` would skip every test; the integration runs use `scripts/integ-run.py`, which makes `enable_network()` a no-op (TC_00_Direct uses no network).

## Branch (after council round 2)

- a325bb78be0c304e4e7923fd1e768a58138d8f40 Disallow --trusted-key (fix)
- 591be64571e099b8a51ade9b78f1d46dde3c2676 tests: add tests for --trusted-key
- tree dc7edf09085887e75792ad200c5e80270d8785ce; reverted arm 37c88cc (tree ea9a187a, base + tests)
- round-1 tree (superseded): 3eb779d + 9857bc7, tree 12c43196

## Size (C3.1) and duplication (C3.7)

`git diff --numstat 7cf7339 591be64`: gpg-client-wrapper 33+/1-, src/gpg-common.h 0+/1-, tests 88+/0-. 35 changed non-test lines (style-check: 37 counted before round 2), over 30 because the refusal for commands that don't encrypt (asked for in council round 1, #61) needs the two flags and the check after the loop, and the file handles both forms of every option with an argument it drops or maps.

- `options+=( --always-trust )` in gpg-client-wrapper: 0 on base, 2 on head (the `--trusted-key=*` and `--trusted-key` arms, the file's two-arm idiom).
- `trusted_key=1`: 0 on base, 2 on head (same two arms). `encrypt=1`: 0 on base, 1 on head.
- `Missing argument to %s`: 9 on base, 10 on head (each arm with an argument checks it, as its neighbours do).
- `opt_trusted_key` in src/gpg-common.h: 3 on base, 2 on head (allow-list entry removed; enum and long option stay for the "Forbidden option" message).
- tests: `faked-system-time` 5 on base, 6 on head (the helper backdates its key like setUp, test_040 and test_041); `--quick-gen-key` 1 on base, 2 on head (test_032 uses it in the backend, the helper in the frontend); `backend_trust()` 0 on base, 4 on head (one helper, called by both tests and the import helper).

## Integration tests: what happened

- 02:19:37-02:26:52Z: one `qubes.tests.run` window on perf2bm under `/root/e2e/LOCK` with qubesd stopped
  (`scripts/integ.sh`, `scripts/integ-run.py`). Stock test_090 failed as expected ("Tuples differ: ('u', 'u') !=
  ('-', '-')", journal 02:19:58Z), then an `AttributeError: 'NoneType' object has no attribute 'name'` in its
  cleanup left the frontend running and test_091 hung. Worse: the test process served the qubesd sockets and
  handled EXP-U73's admin calls, starting their qubes from `qubes-test.xml`. I stopped the run (integ.sh then
  restarted qubesd and removed the test qubes: 0 left, no suspended dm devices) and wrote a note for EXP-U73 in
  SWAP.log (02:29:35Z). No more qubesd stops on shared hosts.
- From 02:32Z: `scripts/integ-adapter.py` runs the unchanged `TC_00_Direct` methods against qubes made with
  `qvm-create`/`qvm-run` through the running qubesd (only `ExtraTestCase.setUp/tearDown/enable_network/
  create_vms/qrexec_policy` replaced). Own names `e2e-sg11398-t-*`, own policy file, no lock needed.
- 02:37:42Z: I started repeat runs while the full-class run was still going (same qube names); each repeat
  stopped at `qvm-create` ("already exists") before registering any clean-up, so the full run was untouched.

## style-check answers

- commit-msg (both): 0 failures. S11 `dash_semicolon` WARNs are the `--` of GnuPG option names (`--trusted-key`, `--always-trust`), which must stay as spelled. INFO S2 heavy_subject and S3 passive are low-priority re-read prompts; re-read, kept.
- shape (round-1 tree): 0 failures; WARN size 37 > 30, reason above.

## Final test results (17 Dec)

- Second host (perf3bm, no clock changes, adapter, qubesd untouched): main FAIL/FAIL, fix ok/ok, reverted FAIL/FAIL
  ("Tuples differ: ('u', 'u') != ('-', '-') : the backend trusts the key"); whole TC_00_Direct class with the fix:
  Ran 16 tests in 972.586s, OK.
- First host (perf2bm): same results, apart from one false failure of test_090 during EXP-U73's +7200 s clock arm
  (02:34:13-02:34:26Z); 8 diagnostic repeats with steady clocks passed.
- Council round 3 (shape) said shrink; held for the orchestrator (SUMMARY.md).
- Memory note reference/projects/qubes-lab-lanes.md corrected: no qubes.tests.run on shared dom0s; use the adapter.

## Resume after the orchestrator's decision (17 Dec)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review 2026-12-17T14:39:13Z
guide read: qubes-app-linux-split-gpg 2026-12-17T14:39:13Z (references/repos/qubes-app-linux-split-gpg.md, again after the restart)

## Shape round 4 (17 Dec)

- 14:43-14:46Z: `council.py --round 4 --kind shape` on the same tree dc7edf09 (GRANT-ROUND-4), with
  `council-context-r4.md` and `logs/20-mixed.log` as context and a question asking to judge the tree with that evidence.
  GPT 6.3 Astra (actual gpt-6.3-astra, 137 s): shrink, 2 blocking, the same as round 3 (remove the mapping and test_091).
  It accepts the sops regression as real and reproduced the trust widening on GnuPG 2.4.4 (encrypting to an unrelated
  key B: `--trusted-key A` exit 2, `--always-trust` exit 0).
- Held as the resume note asked: no PR text, no queue item. Options (B recommended, C) in SUMMARY.md, answers in
  COUNCIL round-4/RESPONSES.md.
- Facts checked for the round-4 context: `--always-trust` is allowed since 8654ded (marmarek, 2014-05-01), not 2015 as
  round-3 RESPONSES said; 3c52800 first shipped in 2.0.63 (fa04403, 2022-08-06); d1b3dff was merged in bbe430c
  ("Merge remote-tracking branch 'origin/pr/31'", 23 Jan 2020).
- Thread re-check 14:40Z: #11398 unchanged (DemiMarie's comment only; the live timeline's only reference since then is our
  tracker commit 4c0ba0b), 0 open PRs in the repository, no queue item for split-gpg v1.

# Fable 5.2 Handoff for QubesOS/qubes-core-admin#1014

**Status: BLOCKED (needs a Claude Fable 5.2 writer to amend the commit message and finish rounds 3–4 + live proof).**
This lane fell back to `ai-gateway/gemini/gemini-4-neon` at message 102 because `anthropic/claude-fable-5-2` hit:
`The anthropic account is out of credit. Add credit to it, or choose another configured provider.`
Per the standing Gemini rule (14 Dec), Gemini did NOT amend commit `3283b049`, did NOT write any submitted code/commit text, and did NOT write any user-facing proof README.

## What is already done
- `DECISION.md`, `PLAN.md`, `RCW2B-1014/round-1/RESPONSES.md`, `PR-1014/commit-msg.txt`, and commit `3283b04961c4ffe32da836215d8bc5622d825dda` (tree `57656ee482ef464be4beceb9b2672117190e6c4c`) on branch `fix/dispvm-sync-audiovm-guivm-tags` in `wt/new1014` (based on `origin/main` `54618967`) were ALL written by **Claude Fable 5.2** before message 102.
- Size shrunk from old head `2e89e6fd` (+63 -1) to `3283b049` (+47 -1; production files `qubes/ext/gui.py` +7 and `qubes/ext/audio.py` +10 -1 are byte-identical to `2e89e6fd`; `qubes/tests/app.py` shrunk from +46 to +30 using existing `self.appvm_alt`).
- Council round 1 (`shape` on old head `2e89e6fd`): `blocking` (1 point from GPT on test setup — already fixed in `3283b049`). Record: `aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/RCW2B-1014/round-1/`.
- Council round 2 (`patch` on `3283b049`): **all 3 critics (`gpt-6.3-astra`, `gemini-4-neon`, `claude-opus-5-5`) approved the code and tests 100%**; all 4 blocking points are strictly about commit-message body clarity/accuracy. Record: `aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/RCW2B-1014/round-2/`.
- **All CI and unit checks already verified green on `3283b049` (`wt/new1014`):**
  - Full unit suite (`logs/full/new1014.txt`): 1074 passed, 14 failed, 36 errors, 126 skipped, 3 xfailed (`fails=50`, strict subset of `main`'s 55 container-env failures; `comm -13 main.fails new1014.fails` is empty).
  - Whole `qubes/tests/app.py`: 56 passed vs 54 on `main` (same 4 container-pool failures).
  - `qubes/tests/ext_gui.py`, `ext_audio.py`, `ext_admin.py`, `vm/dispvm.py`: 62 passed on both `main` and `new1014`.
  - 3-arm 4-subtest `unittest` verification (`logs/arms/1014-subtests.txt`): with fix `OK` (`tests=2 failures=0`); reverted (`gui.py`/`audio.py` from `main`) `FAILED (failures=4)` (all 4 subtests fail: `guivm='dom0'`, `guivm=None`, `audiovm='dom0'`, `audiovm=None`); restored `OK`.
  - In-process patch coverage (`logs/arms/1014-extra.txt`): 100% (`qubes/ext/gui.py` `[109, 110, 113, 114]`, `qubes/ext/audio.py` `[70, 95, 96, 99, 100]`, 0 missing).
  - Lint (`logs/lint/lint-new1014.txt`): `black -l80` exit 0, `pylint 4.2.0` 10.00/10 (0 messages), `mypy 1.16.0` exit 0.
  - Backport check: `git cherry-pick --no-commit 3283b049` onto `origin/release4.3` (`d092db8b`) applies cleanly with zero conflicts.

## Exact remaining steps for Fable 5.2

1. **Answer `RCW2B-1014` round 2 (`RESPONSES.md`):**
   - **Accept all 4 blocking commit-message points** (Opus B1, GPT B1, Neon B1 & B2):
     - Lead paragraph 1 with the user-visible symptom (not the mechanism): a disposable whose disposable template sets a non-default `guivm` or `audiovm` (another qube or `None`) keeps the tag of the system default, and "A qrexec policy rule for the stale tag can then match the disposable." (Avoid writing `@tag:guivm-*` / `@tag:audiovm-*` as literal policy syntax per GPT B1.)
     - Paragraph 2: short, unambiguous sentences without stacked parentheticals or vague pro-forms ("the one", "its only one", ambiguous "that"/"it"): the GUI and audio extensions add these tags on `domain-init`, when a new disposable's `guivm` and `audiovm` still hold the system defaults; `DispVM.__init__()` copies the disposable template's properties afterward via `clone_properties()`, which fires no `property-set` events.
     - Keep body <= 9 lines wrapped at 72 columns; keep subject `Sync guivm and audiovm tags after cloning properties` (52 chars); end with `Fixes QubesOS/qubes-issues#11371`.
   - **Non-blocking notes:**
     - Opus NB1 (whole-module & CI lint runs): already verified above (`logs/full/new1014.txt`, `logs/lint/lint-new1014.txt`, `logs/arms/1014-extra.txt`, `logs/arms/1014-subtests.txt`).
     - Opus NB2 (handler comment conditional wording "would stay"): either leave code untouched to keep tree `57656ee4` unchanged (GPT explicitly recommended keeping the comments) or update the 2 comment lines before the shape round.
     - Neon NB1 (`proplist` check in `on_clone_properties`) and NB2 (mock unit test in `ext_audio.py` for `"clone-properties"` filter): reject to keep the diff minimal and avoid extra guards/mocks not needed for the bug (GPT explicitly recommended keeping the handlers as is without another conditional).
     - Opus NB3 & GPT NB6 (sibling `self.tags.update(template.tags)` explicit-override case): keep out of this PR (recorded in `TRACKER-NOTES.md` #1) and include one sentence in `FACTS.md` so the Opus prose step states it is not covered here.
     - GPT NB7 & Opus NB4: state in `FACTS.md` that Qubes OS 4.3 is affected and the commit cherry-picks cleanly to `release4.3` (`d092db8b`), and distinguish the prior live run (`2e89e6fd`) from the fresh live run on the final commit.

2. **Amend commit `3283b049` (message only — code unchanged -> tree stays `57656ee482ef464be4beceb9b2672117190e6c4c`):**
   - Run `council.py --item RCW2B-1014 --round 3 --kind patch` until clean, then `--round 4 --kind shape` on the final tree hash.
   - Note: `qubes/ext/gui.py` and `qubes/ext/audio.py` are byte-identical to `2e89e6fd`, which was already live-tested on bare metal in `proofs/QubesOS__qubes-core-admin__1014/README.md` (`993fe4e6`); per GPT NB7 and `PROOF-RULES.md`, also run a fresh 3-arm live test (stock `4.3.53` -> `4.3.53` backport of final commit -> stock `4.3.53` again) on `perf2bm` or `perf3bm` (control RPM `rpms/ctl/qubes-core-dom0-4.3.53-1.ctl.fc41.noarch.rpm` is already built and verified against stock!).
   - Write `PR-1014/FACTS.md`, `push.md`, bundle, and queue `pr-revision` (`not_before: ""`).

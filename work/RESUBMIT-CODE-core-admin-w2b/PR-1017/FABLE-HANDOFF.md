# Fable 5.2 Handoff for QubesOS/qubes-core-admin#1017

**Status: BLOCKED (needs a Claude Fable 5.2 writer).**
This lane fell back to `ai-gateway/gemini/gemini-4-neon` at message 102 because `anthropic/claude-fable-5-2` hit:
`The anthropic account is out of credit. Add credit to it, or choose another configured provider.`
Per the standing Gemini rule (14 Dec), Gemini did NOT write or commit any code or submitted text for PR #1017.

## What is already done
- `DECISION.md` and `PLAN.md` written by Claude Fable 5.2 (messages 1..101).
- Council round 1 (`plan`, `RCW2B-1017/round-1`) **completed** with 3 valid critiques from 3 families:
  - `openai/gpt-6.3-astra`: 2 blocking points (`blocks submission`)
  - `ai-gateway/gemini/gemini-4-neon`: 3 blocking points (`blocks submission`)
  - `anthropic/claude-opus-5-5`: 1 blocking point (`blocks submission`)
  - Record: `/srv/lanes/council/RCW2B-1017/round-1/` and `aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/RCW2B-1017/round-1/`
- Uncommitted draft diff in `wt/new1017` (also saved as `PR-1017/fable-draft-pre-council.diff`) was written by Fable 5.2 **before** round 1 finished; it uses `else: raise` and does NOT yet implement the round-1 consensus below. Untouched by Gemini.
- Baseline `main` (`54618967`) control RPM already built: `/srv/lanes/RESUBMIT-CODE-core-admin-w2b/rpms/mainctl/qubes-core-dom0-4.4.1-1.mainctl.fc41.noarch.rpm`.
- Baseline `main` full unit tests (19 failed, 1067 passed, 126 skipped, 3 xfailed, 36 errors; 55 environmental failures in container) and lint (`black -l80` exit 0, `pylint` 10.00/10 with 0 messages, `mypy` exit 0) already recorded in `logs/full/main.*` and `logs/lint/lint-main.txt`.

## Exact synthesis of RCW2B-1017 round 1 for Fable 5.2 to implement

1. **Production code (all 3 critics chose Option A with `self.enforce()`):**
   In `qubes/api/admin.py` `QubesAdminAPI._get_template_feature_options()`:
   ```python
   if "+" in self.arg:
       untrusted_feature, untrusted_options = self.arg.split("+", 1)
       self.enforce(
           untrusted_options == "deferred",
           reason="Option must match: deferred",
       )
       active = False
   else:
       untrusted_feature = self.arg
   return untrusted_feature, active
   ```
   - Matches sibling `vm_shutdown()` (`qubes/api/admin.py:1274-1285`) which uses `self.enforce(..., reason="Argument must match: ...")`.
   - **Omit `_validate_feature_name()` and do NOT add an empty-feature-name check** (GPT + Opus agree; reject Neon's empty-name point in `RESPONSES.md`): `AbstractQubesAPI.__init__()` (`qubes/api/__init__.py:207-219`) already restricts `self.arg` to `[a-zA-Z0-9_.+-]`, and verified on `main` `54618967` that `+deferred` already returns `QubesFeatureNotFoundError`. Changing `+deferred` from `QubesFeatureNotFoundError` to `ProtocolError` is a behavior change beyond the bug (C3.3), and `#790` scoped `_validate_feature_name()` to `Set`/`Remove` only.

2. **Two-commit split (GPT BLOCKING #1 + Neon BLOCKING #2, per Ben Grande's #1006 / C4.3 / `FAMILY.md` item 15):**
   - **Commit 1 (`tests:`):** baseline-passing test on `main` in `qubes/tests/api_admin.py` (`TC_00_VMs`) verifying `CheckWithTemplate` and `CheckWithTemplateAndAdminVM` with distinct `self.template` (`"deferred-val"`) vs `self.vm.active_template` (`"active-val"`) values (feature absent on `self.vm`), covering both plain and `+deferred` calls. Must pass on unmodified `main` (`54618967`) and gives 100% patch coverage on the re-indented `active = False` line.
   - **Commit 2 (fix + failing-before rejection test):** the `self.enforce(...)` change in `qubes/api/admin.py` + compact rejection test in `qubes/tests/api_admin.py` seeding `self.vm.features["test-feature"] = "some-value"` (so `main` returns `"some-value"`, proving the bug) and testing `test-feature+invalid`, `test-feature+`, and `test-feature+deferred+x` on both `CheckWithTemplate` and `CheckWithTemplateAndAdminVM` (asserting `ProtocolError` and `assertFalse(self.app.save.called)`). Total added test lines stay well under 60 lines (passes `shape_check.py` `test-ratio`).

3. **Commit messages (Opus BLOCKING #1 + GPT BLOCKING #2 + Neon NON-BLOCKING):**
   - Subject <= 60 chars, no backticks, no `+options`: e.g. `api/admin: reject unknown options in CheckWithTemplate*` (55 chars, GPT) or unprefixed `Reject unknown options in feature.CheckWithTemplate*` (52 chars, Neon/guide).
   - Body wrapped at 72 columns, no backticks, no test-run diary: name both `admin.vm.feature.CheckWithTemplate` and `admin.vm.feature.CheckWithTemplateAndAdminVM`; state accurately that "The exact deny rule misses the suffixed argument, and the fallback rule allows it" (GPT B2); state explicitly that `+NAME+deferred` remains accepted so a feature is reachable only as `+NAME` and `+NAME+deferred`, allowing a policy to deny both (Opus B1); end with `Fixes QubesOS/qubes-issues#11374`.
   - Author/committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no `Co-authored-by` trailer.

4. **Remaining steps for Fable 5.2:**
   - Write `/srv/lanes/council/RCW2B-1017/round-1/RESPONSES.md` (answering every blocking & non-blocking point from GPT, Neon, Opus) and record the choice at the end of `PR-1017/PLAN.md`.
   - Discard the pre-council draft in `wt/new1017`, implement Commit 1 and Commit 2, read every touched function in full.
   - Run 3-arm tests (commit 1 passes on `main`; commit 2 fails on `main`, passes with fix, fails on revert), full unit suite (compare fails against `logs/full/main.fails`), `black -l80`, `pylint` (10.00/10), `mypy`, and `patch-coverage`.
   - Run council round 2 (`--kind patch`) until clean, then final `--kind shape` round with `git rev-parse HEAD^{tree}` recorded.
   - Run live E2E proof in a **private nested Qubes OS 4.3.2 lab** on `aws3`/`aws4` (safer than bare metal because `main` `54618967` changed `templates/libvirt/xen.xml` to `<on_reboot>preserve</on_reboot>` and uses `VIR_DOMAIN_EVENT_STOPPED_REBOOT`): install `main` `54618967` control RPM -> patched RPM -> reverted `main` RPM; test distinct `active_template`/`template` `+deferred`, unknown suffixes, custom deny+allow qrexec policy, and normal-use regressions.
   - Write `PR-1017/FACTS.md` (stating `release4.3` `d092db8b` lacks the parser so Qubes OS 4.3 is not affected, and noting that issue #11374 needs its `affects-4.3` label/text corrected separately), `push.md`, bundle, and queue `pr-revision` (`not_before: ""`).

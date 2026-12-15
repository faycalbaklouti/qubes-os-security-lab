# Fable 5.2 Handoff for QubesOS/qubes-core-admin#1015

**Status: BLOCKED (needs a Claude Fable 5.2 writer).**
This lane fell back to `ai-gateway/gemini/gemini-4-neon` at message 102 because `anthropic/claude-fable-5-2` hit:
`The anthropic account is out of credit. Add credit to it, or choose another configured provider.`
Per the standing Gemini rule (14 Dec), Gemini did NOT write or commit any code or submitted text for PR #1015.

## What is already done
- `DECISION.md` and `PLAN.md` written by Claude Fable 5.2 (messages 1..101).
- Council round 1 (`plan`, `RCW2B-1015/round-1`) **completed** with 3 valid critiques (`claude-opus-5-5` returned a 182-byte non-answer and was replaced by `gemini-4-carbon`):
  - `openai/gpt-6.3-astra`: 1 blocking point (`blocks submission`)
  - `ai-gateway/gemini/gemini-4-neon`: 5 blocking points (`blocks submission`)
  - `ai-gateway/gemini/gemini-4-carbon`: 2 blocking points (`blocks submission`)
  - Record: `/srv/lanes/council/RCW2B-1015/round-1/` and `aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/RCW2B-1015/round-1/`
- Unmodified `v4.3.53` control RPM (`rpms/ctl/qubes-core-dom0-4.3.53-1.ctl.fc41.noarch.rpm`) already built and verified byte-identical to stock `qubes-core-dom0-4.3.53-1.fc41.noarch.rpm` on all Python files (`logs/build/compare-stock-ctl.txt`).
- Baseline `main` (`54618967`) full unit tests (`logs/full/main.*`) and lint (`logs/lint/lint-main.txt`) already recorded.
- Worktree `wt/new1015` (branch `fix/preload-dispvm-refresh-firewall-tags` on `origin/main` `54618967`) is clean and ready for Fable 5.2.

## Exact synthesis of RCW2B-1015 round 1 for Fable 5.2 to implement

All 3 critics unanimously chose **Option A** (firewall-only: drop tag comparison & tag handler, leaving tags in `TRACKER-NOTES.md` #2 because `AdminExtension.on_tag_add` / `tag-created-vm-with` causes naive tag comparison to mark fresh preloads permanently outdated), with the following required adjustments:

1. **Placement of firewall comparison (`qubes/vm/dispvm.py`, Neon B1 + GPT NB1):**
   - Place the check **immediately AFTER the `for vol_name, vol in self.volumes.items():` loop and BEFORE `appvm_props = appvm.property_dict()`** — NOT next to `has_ephemeral_storage`!
   - Reasons: (a) `ephemeral-storage` (`c7ad6884`) is absent from `origin/release4.3`, so placing the hunk after `vol.is_outdated()` matches both `main` and `release4.3` for clean `-x` cherry-picking; (b) avoids lazily loading `firewall.xml` before `vol.is_outdated()` can return early.
   ```python
   if self.firewall != appvm.firewall:
       differed["firewall"] = ["rules"]
       return differed
   ```

2. **Handler in `DVMTemplateMixin` (`qubes/vm/mix/dvmtemplate.py`):**
   - One handler on `"firewall-changed"` guarded by `if not getattr(self, "template_for_dispvms"): return`, calling `self.refresh_outdated_preload(delay=30)` (matching Ben Grande's `f03fe7bc` and `4bb6e66a`; do NOT cite AI-authored `c7ad6884` as maintainer precedent).

3. **Startup / pending-request lifecycle check (GPT BLOCKING #1 — MUST CHECK LIVE):**
   - `qubes/vm/dispvm.py:588-598`: `is_preload` is `True` when `self.name in preload_dispvm or self.preload_requested`, and `refresh_outdated_preload()` schedules `cleanup()` for outdated preloads.
   - In the live test, explicitly test changing the disposable template's firewall while a preload is still starting / during a pending request, and compare against stock + a property change: check completion, cleanup, refill, and `qubesd` journal (`Task exception was never retrieved`). If Option A introduces an unhandled startup exception not present on stock (or if it is safer to avoid), resolve it or choose Option C (comparison in `is_preload_outdated()` only).

4. **Unit tests (Neon B5 + GPT NB5 + Carbon NB5):**
   - In `qubes/tests/vm/dispvm.py` (`test_024_is_preload_outdated`): test firewall mismatch (`{"firewall": ["rules"]}`) and restored equality after `dispvm.firewall.clone(self.appvm.firewall)` (placed cleanly before the `netvm` change or with `del self.appvm.netvm`).
   - In `qubes/tests/vm/mix/dvmtemplate.py` (`test_061_refresh_outdated_preload_firewall`): reuse `TC_00_DVMTemplateMixin.setUp()`'s existing `self.appvm` (do NOT create `test-vm-other` — Carbon NB5): assert `firewall-changed` calls `refresh_outdated_preload(delay=30)` once when `template_for_dispvms=True`, and after clearing `self.app.default_dispvm = None` and setting `self.appvm.template_for_dispvms = False`, assert it is NOT called.

5. **Commit message & factual accuracy (Neon B2, B3, B4 + GPT NB4, NB7 + Carbon B1, NB3, NB7):**
   - **Subject (<= 60 chars, unprefixed capitalized imperative, Qubes glossary terms):** e.g. `Refresh preloaded disposables on firewall change` (48 chars) or `Discard preloaded disposables when firewall changes` (51 chars). Avoid `dispvm:` prefix, shorthand `"preloads"`, bare `"template"` (use `"disposable template"`), and noun stack `"template firewall change"`.
   - **Body (3–5 lines wrapped at 72 cols, active voice):** state what breaks (a disposable template's firewall change leaves waiting preloaded disposables with old rules), what changes (`is_preload_outdated()` compares firewall rules; `firewall-changed` calls `refresh_outdated_preload(delay=30)`), and **do NOT claim `Firewall.__eq__` is exact for expiring rules** (Neon B2: `Firewall.save()` skips expired rules on disk while leaving the expired `Rule` in `appvm.firewall.rules` in memory, so expired rules stay out of scope here and belong in `qubes/firewall.py` / PR #999; GPT NB4: `Firewall.__eq__` compares ordered API rules including comments).
   - **Trailer:** bare `QubesOS/qubes-issues#11372` (NOT `Fixes`, because tag staleness remains open; explained in `FACTS.md` with the `AdminExtension.on_tag_add` / `tag-created-vm-with` reason).

6. **Remaining steps for Fable 5.2:**
   - Write `/srv/lanes/council/RCW2B-1015/round-1/RESPONSES.md` and record the choice in `PR-1015/PLAN.md`.
   - Implement the single commit in `wt/new1015` (author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no `Co-authored-by`).
   - Run 3-arm unit tests, full unit suite vs `logs/full/main.fails`, `black -l80`, `pylint` (10.00/10), `mypy`, patch coverage, and `git cherry-pick --no-commit` onto `origin/release4.3` (`d092db8b`).
   - Run council `patch` round(s) until clean, then final `shape` round recording `git rev-parse HEAD^{tree}`.
   - Build a fresh Qubes OS 4.3.53 backport RPM (neutral release tag, not `.pr1015`, per Carbon B2 / C4.4) and run a fresh 3-arm live test (stock `4.3.53` -> patched -> stock `4.3.53`, role-named qubes in public excerpts, plus the 5 must-keep-working checks and the startup-race check from GPT B1).
   - Write `PR-1015/FACTS.md` for the Opus prose step: **tag `[sec:mid]`** (aligned with `SEC-KIND-SWEEP-20261214` and `#11372`), all 4 D4.1 security-grounds slots (compromised disposable, net qube firewall enforcement boundary, opt-in preloaded disposables precondition, live ping/packet proof), R4.3 affected + clean cherry-pick, `#1000` `qubesd`-restart limitation + expiring-rules/#999 limitation + deferred tags limitation, symptom-first PR title (`<= 70` chars before `[sec:mid]`), `push.md`, bundle, and queue `pr-revision` (`not_before: ""`).

# Responses to council round 1 (plan), QubesOS/qubes-core-admin#1000

Written by the code author, anthropic/claude-fable-5-2, 14 Dec 2026 (session 3). An earlier RESPONSES.md for this round was written by ai-gateway/gemini/gemini-4-neon while the lane ran on the availability fallback; it was withdrawn (lane dir, `gemini-internal-notes/`) and is not used here.

## Decision

Neither A nor B as written. The handler stays in `DispVM` on `domain-create-on-disk` and saves when the cloned rules differ from what loading from disk gives: `if self.firewall != qubes.firewall.Firewall(self): self.firewall.save()`. The gemini-4-carbon critic described this condition in words; I checked it against the code and wrote the code and the test myself.

Why: it keeps the creation of a disposable with default rules exactly as it is (no file, no event, no write), which B does not, and it asks the disposable's own `Firewall` instead of testing another qube's file, which A does. No maintainer comment decides between A and B; the plan's claim that marmarek's #999 remark supports B is withdrawn (CG7: that remark is about loading, which writes nothing).

Checked in the code on `main` 54618967: `Firewall.__eq__` compares the rules (`qubes/firewall.py:460-463`); `Firewall.load()` gives the default rule when the file is missing (`:484-501`); `libvirt_domain` returns `None` for a domain libvirt doesn't know (`qubes/vm/qubesvm.py:1173-1193`), so `firewall-changed` fired by `save()` at creation only finds the qube not running (`qubes/vm/mix/net.py:757-762`).

## openai/gpt-6.3-astra

- BLOCKING 1, B changes default disposables beyond the bug: accepted, B is dropped. I don't rely on the quoted `has_firewall()` line: that helper was removed in b73db061 and isn't on `main`. The reason is C3.3.
- BLOCKING 2, B breaks creation tests that mock `os.makedirs`: accepted. My own run of B before this round shows it: 16 tests fail that pass on `main` (`PR-1000/proto-B-unconditional/failed-ids.txt`, 15 in `TC_00_DispVM`, 1 in `TC_00_DVMTemplateMixin`).
- BLOCKING 3, the test must save the template's firewall under A: no longer applies. The chosen condition doesn't read the template's file. The test sets the rule on the template in memory, which is what `DispVM.__init__()` clones (`qubes/vm/dispvm.py:441`). Three arms are recorded: fails on the base, passes, fails with `qubes/vm/dispvm.py` reverted (`PR-1000/unit-arms/arms.txt`).
- NON-BLOCKING, keep the `DispVM` hook and `Firewall.save()`, reject C: accepted.
- NON-BLOCKING, A repeats a file-presence check: resolved, there is none. CG2 counts: `os.path.join(<dir_path>, <firewall_conf>)` 3 places on base, 3 on head; `os.path.exists(firewall_conf)` 2 on base, 2 on head.
- NON-BLOCKING, `save()` arms the expiry timer and the disposable's directory is removed later: accepted as a live check (create a disposable from a template with an `expire=` rule, remove it before the rule ends, read the qubesd log). Whatever it shows is true on `main` for any qube removed before its temporary rule ends, so it goes into the tracker as its own note and into FACTS.md as a limit, not into this PR.
- NON-BLOCKING, reuse `_create_dispvm()`: accepted, `test_034_inherited_firewall_saved` uses it.
- NON-BLOCKING, the old live proof doesn't show the loss after a restore and covers 50ef69c4: accepted. The live run is repeated on the new tree and the backup check restarts qubesd after the restore.
- NON-BLOCKING, timing: accepted, no timing run and no performance claim.
- NON-BLOCKING, wording (five points): accepted. "a disposable template with the default firewall rules", "a named disposable and a disposable started with `qvm-run --dispvm`", the subject names the rules (`Save firewall rules cloned from the disposable template`), the body is split into short sentences, `Fixes QubesOS/qubes-issues#11318` is last and there is no trailer.

## anthropic/claude-opus-5-5

- BLOCKING, B's test plan is wrong, B breaks 16 tests; keep B and patch `Firewall.save` in two `setUp`s, new test in `api_admin.py`: the finding is accepted, it matches my run. The proposed repair is rejected: it edits two existing fixtures whose tests don't test this bug (CG5) and hides the new write from 16 tests. With the chosen condition those tests pass untouched. The new test stays in `TC_00_DispVM`, where the creation tests are, with `_create_dispvm()` and a temporary base directory.
- NON-BLOCKING, why not A: answered in the decision. The condition is not there for the mocks: it keeps default disposables unchanged.
- NON-BLOCKING, say that every disposable now has a `firewall.xml`: no longer true. The commit body says the default case still creates no file.
- NON-BLOCKING, existing named disposables that lost their rules are not repaired: accepted, a limit in FACTS.md. No migration code.
- NON-BLOCKING, timing numbers: accepted, none.
- NON-BLOCKING, #999: accepted. No timer code here and no claim about expiry.
- NON-BLOCKING, handler form: accepted, `def on_domain_create_on_disk(self, _event, **_kwargs) -> None:` like its neighbours, no `import os`. `import qubes.firewall` is added because the handler names `qubes.firewall.Firewall`.
- NON-BLOCKING, subject: accepted in substance (55 characters, unprefixed).

## ai-gateway/gemini/gemini-4-carbon

- BLOCKING 1, reject B and compare with a freshly loaded `Firewall`: accepted, see the decision.
- BLOCKING 2, the test doesn't match A: resolved by the decision.
- NON-BLOCKING, keep the placement, one test, one commit, `Fixes` with a space, no trailer: accepted.
- NON-BLOCKING, `_create_dispvm()` and `test_034_`: accepted.
- NON-BLOCKING, the backup and restore scenario, no timing: accepted. Restoring only the named disposable while its disposable template still has the rule clones the rule again, so the check restarts qubesd after the restore.
- NON-BLOCKING, wording (four points): accepted for the commit message and for FACTS.md.

## ai-gateway/gemini/gemini-4-neon

No valid critique (empty answer). The round still has three valid critiques from three families.

## Sizes

`git diff --shortstat` against the base: 219 insertions (PR head 50ef69c4) before, 26 insertions after (10 non-test lines, 16 test lines).

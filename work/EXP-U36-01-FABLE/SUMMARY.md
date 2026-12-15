# EXP-U36-01-FABLE: summary

Status: done. Nothing was posted, pushed, mailed or published. Two items wait in `JUDGE-QUEUE/items/`: `EXP-U36-01-FABLE-issue` (a new issue on QubesOS/qubes-issues) and `EXP-U36-01-FABLE-pr` (a new PR on QubesOS/qubes-core-admin). The issue goes first, because the PR's commit names it.

## The finding, confirmed live without Gemini

Qubes OS 4.4 (development) defers the template change of a running qube to its next start. Even so, the Whonix and Kicksecure extensions update the qube's tags at once when an administrator switches it to or from a Whonix or Kicksecure template. The qrexec policy that follows those tags then applies to a qube that still runs the old system.

Security grounds:
- Attacker: code in a compromised qube that is running and makes its own qrexec calls.
- Boundary: dom0's qrexec policy decision.
- Precondition: an administrator switches that running qube to or from a Whonix or Kicksecure template, which only 4.4 allows.
- Shown live, and stopped by the fix: the still-running Whonix-Workstation can read the dom0 clock with `qubes.GetDate`, and a still-running Fedora qube gets `y` from `sdwdate-gui.ConnectCheck` in `sys-whonix`.

Limits, stated in both texts: the qube is meant to get that access at its next start. `qubes.OpenURL` and `qubes.OpenInVM` to a qube that isn't a Whonix-Workstation evaluate to `ask`, not allow. No Tor bypass, address leak or code execution was shown. Qubes OS 4.3 refuses the change. Tag `[sec:low]`: every valid critique of rounds 1 to 4 chose it, and none of the later rounds questioned it.

Owner: qubes-core-admin. `template_changed()` in `qubes/vm/appvm.py` set `active_template` to the old template only in the `property-set:template` handlers of `AppVM` and `DispVM`. Those run after the extension handlers, which are registered on `LocalVM` (`qubes/events.py`: post events run base classes first). The fix records the old template in `property-pre-set:template`, the way `NetVMMixin.on_property_pre_set_netvm` records a deferred netvm change. That fixes both add-ons, and any later extension, in one place. The add-ons stay unchanged.

## Live test

Qubes OS 4.4.1 (development) ran in a throwaway overlay of `base-r44dev-20261214.qcow2` on aws4 (lab `u36f`, dom0 boot_id 6017e654-9932-4833-b107-ce10721d6aaf). KSM was on in the host and off in dom0; the claims are functional only. The installed files under test equal upstream `main` (sha256): `qubes/vm/appvm.py` (core-admin fb2b66d8), `qubeswhonix/__init__.py` (whonix cc2b3689), `qubeskicksecure/__init__.py` (kicksecure a889f199). Only the `current` repository was enabled.

| Run | `qubes-core-dom0` | Whonix-Workstation to Fedora: `qubes.GetDate` | Fedora to Whonix: `sdwdate-gui.ConnectCheck` | Fedora to a `kicksecure` template: `sdwdate-gui.ConnectCheck` |
|---|---|---|---|---|
| Stock, 09:57 to 10:05Z | 4.4.1-1.96 as installed | answered | `y` | `y` |
| Patched, 10:05 to 10:14Z | built from fb2b66d8 plus the fix (02e01cde) | refused | refused | refused |
| Reverted, 10:14 to 10:22Z | built from fb2b66d8 | answered | `y` | `y` |

The reverted log equals the stock log once timestamps and disposable names are normalized: only the run label and the package release differ.

The patched run also passed the must-keep-working list:
- halted qubes take a new template at once
- shutdown applies the new template
- a change and change back
- a second change while running
- a value that isn't a template
- named and unnamed disposables
- a disposable template with a running disposable
- a qubesd restart with a change pending
- Admin API events
- no tracebacks

In G3 the first shutdown of the named disposable took 81 s (journal in the proof folder). Section G repeated alone with the fix (10:27 to 10:29Z) shut it down in 12 s and 8 s.

Teardown at 10:31:10Z on aws4: `dom0-mux@u36f` inactive, qemu pid 3053485 stopped, `/srv/e2e/u36f` removed, no `u36f` process left, `CAPACITY OK`. Checked again at 13:31Z: nothing of this lane remains on aws3 or aws4.

Who ran it: Claude Fable 5.2 wrote the run scripts and started the three-run chain at 09:57Z (attempt 6). Claude Opus 5.5 took over from 10:19Z, after the writer gate moved the lane. Opus repeated section G, read every log, tore the lab down and wrote all the texts. The transcript model mix of the whole lane is Claude Fable 5.2 and Claude Opus 5.5 only (`scripts/modelmix.py`), with no Gemini turn.

## Unit tests, lint, full suite

The unit tests ran in a Fedora 41 container (Python 3.13.9, pytest 8.3.4): `./run-tests qubes/tests/vm/appvm.py qubes/tests/vm/dispvm.py` on four checkouts (`scripts/unit-checkouts.sh`, `work/ci-logs/unit/`).

| Checkout | Result |
|---|---|
| `main` | 42 passed |
| `main` with only the test change | 2 failed, 40 passed |
| the fix | 42 passed |
| the fix with `qubes/vm/appvm.py` and `qubes/vm/dispvm.py` of `main` | 2 failed, 40 passed |

black, pylint 10.00/10 and mypy are clean on `main` and on the fix. The full suite ends with the same 14 failures and 36 errors on both. Checked test by test, they are all storage pool tests:
- 37 can't find a `mkfs` tool.
- 4 find no free loop device.
- 9 find a test directory that already exists.

## The change

One commit on `main` fb2b66d8, tree `38f107f496626a5c92541174a4bcc3f8f54e8b49`, 3 files, 39 insertions, 6 deletions:
- `qubes/vm/appvm.py`: a new `defer_template_change()` and an `AppVM` pre-set handler. `template_changed()` keeps only the reset and the storage update.
- `qubes/vm/dispvm.py`: one call in the existing pre-set handler, after its refusal.
- `qubes/tests/vm/appvm.py`: the shared `defer_tpl()` fixture registers an extension-style handler on `LocalVM` and asserts that it sees the template in use. Its refusal branch asserts that nothing is deferred.

Duplication counts (C3.7) in `qubes/vm/appvm.py` and `qubes/vm/dispvm.py`, base and head:
- `property_is_default("active_template")`: 1 and 1 (moved).
- `vm.active_template = oldvalue`: 1 and 1 (moved).
- `oldvalue == newvalue`: 1 and 2.
- `is_halted()`: 4 and 5.

The extra equality and power-state guard is the first line of the new pre-set helper. All three shape critics kept it: the pre-set and post-set phases each need their own check, and removing either one breaks a case (a no-op assignment to a running qube, or a halted qube).

Author and committer are faycalbaklouti; the commit is unsigned and has no Co-authored-by. Code and test by Claude Fable 5.2; the commit message was revised by Claude Opus 5.5 on the same tree. The current head is `539b9d40`, in `fix-unfinalized.bundle`. `finalize.sh issue <N>` makes the final head with the issue line on the same tree.

## Council record

| Round | Kind and author | Result | Valid critics |
|---|---|---|---|
| 1 | plan, Fable 5.2 | blocking, answered | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 |
| 2 | prose and patch, Opus 5.5 | blocking, answered | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (the Fable slot fell back to Opus) |
| 3 | prose and patch, Opus 5.5 | blocking, answered | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (the Fable 5.1 slot failed) |
| 4 | prose and patch, Opus 5.5 | blocking, answered | GPT 6.3 Astra, Gemini 4 Neon (Carbon timed out) |
| 5 | shape on tree 38f107f4, Fable 5.2 | clean: ship from all three | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (the Opus slot returned nothing) |
| 6 | arbiter round (prose), Opus 5.5 | clean: 0 blocking; "ready" and "ready after the non-blocking changes" | GPT 6.3 Astra, Gemini 4 Neon (Carbon timed out) |
| 7 | confirmation on the final bytes (prose), Opus 5.5 | clean: 0 blocking; both "ready" | GPT 6.3 Astra, Gemini 4 Neon (Carbon timed out) |

The queued `issue.md`, `pr.md`, both titles and `fix.patch` are byte-identical to the inputs of round 7 (sha256 in round-7/RESPONSES.md). The files are in `/srv/lanes/council/EXP-U36-01-FABLE/` on aws2 and in `COUNCIL/EXP-U36-01-FABLE/` on the lab host. Each round has its SUMMARY.md and RESPONSES.md, and round 5 also has TREE.txt. A first start of round 4 was stopped before any critic answered (NOTES.md).

After round 6, the texts took the wording changes both arbiter critics proposed (round-6/RESPONSES.md), so round 7 checked the exact bytes that would be posted. A first start of round 7 stopped at startup, before any critic ran, because its context file was not written yet (NOTES.md).

## Style checks of the final texts

- `issue.md` (`--kind issue --sec`) and `pr.md` (`--kind pr-body --sec`): 0 FAIL, 1 WARN each. The WARN is S6 on the `Models used:` line, which stays one line because the disclosure rule asks for one plain line.
- `commit-msg.txt` (`--kind commit-msg`): 0 FAIL, 0 WARN.
- The proof README (`--kind issue --sec`): 0 FAIL, 1 WARN, the same S6 on its model line.
- Shape (`--kind shape --git work/qubes-core-admin --base fb2b66d8`): 0 FAIL, 1 WARN, for 31 changed non-test lines (above 30). Reason: 17 of them are code (a 6-line helper, a 7-line handler, a 3-line call and one changed condition). The rest are docstring text (8 lines added, 3 removed) and blank lines. All three shape critics read the diff as the smallest change and kept the docstrings.

## Posting steps (judge)

1. Publish the proof:

   ```
   python3 /tmp/opencode/completion-20261212/publish_and_push.py --src /srv/qubes-lab/runs/completion-20261212/EXP-U36-01-FABLE/proof-for-publish/QubesOS__qubes-core-admin__deferred-template-tags --name QubesOS__qubes-core-admin__deferred-template-tags --row "| QubesOS/qubes-core-admin: deferred template tags | stock, patched and reverted qubes-core-dom0 on Qubes OS 4.4.1 (development) | the fix keeps the old tags and the refusals until shutdown | [README.md](QubesOS__qubes-core-admin__deferred-template-tags/README.md) |" --msg "proofs: add the end-to-end record for the deferred template tag fix"
   ```

2. Run `bash /srv/qubes-lab/runs/completion-20261212/EXP-U36-01-FABLE/finalize.sh proof <README permalink>`. It fills `PROOF_URL` and `TRACKER_PROOF_URL` in `issue.md` and `pr.md` and prints their sha256.
3. Pre-judge and post the issue (`EXP-U36-01-FABLE-issue`, Bug report template, `[sec:low]`).
4. Run `bash .../finalize.sh issue <N>`. It writes `Fixes QubesOS/qubes-issues#<N>` into the commit (same tree, checked) and into `pr.md`, creates `fix.bundle` and `fix.patch`, and prints `head_commit`, `tree_hash` and the sha256 values for the verdict. `fix.bundle` doesn't exist before this step, so post_apply holds the PR item until then. The script was tested on scratch copies on this host and on the lab host, against the lab's own core-admin clone. After it runs, the PR body is 64,709 characters (64,723 UTF-8 bytes), with LF line endings, under GitHub's 65,536 limit. Post it through the API, as post_apply does; a later body edit must stay under the limit.
5. Pre-judge and post the PR (`EXP-U36-01-FABLE-pr`), signing at submission.

## Models used (as in the texts)

- Issue: Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.
- PR and proof README: the same, plus "patch and tests by Claude Fable 5.2 with the commit message revised by Claude Opus 5.5".

## Answers to the style-check warnings

- S6 on the `Models used:` line (issue, PR, README): kept as one line, because the disclosure rule asks for one plain line.
- Shape size (31 changed non-test lines): the reason is given above.

## Not covered

- Real hardware. The lab is Qubes OS in KVM, and nothing in the change depends on hardware or timing.
- A real Kicksecure template. The test used a Debian template with the `kicksecure` feature, which is what the extension reads.
- GUI clients.
- Qubes OS 4.3, which refuses the change.
- Extensions outside the repositories read.

## Files

In `/srv/qubes-lab/runs/completion-20261212/EXP-U36-01-FABLE/`:
- the texts: `issue.md`, `issue-title.txt`, `pr.md`, `pr-title.txt`, `commit-msg.txt`
- the change and its tool: `fix-unfinalized.bundle`, `fix.patch`, `finalize.sh`
- the proof folder: `proof-for-publish/QubesOS__qubes-core-admin__deferred-template-tags/`
- the planning record: `PLAN.md`, `CONTEXT-plan.md`, `CONTEXT-round2.md`, `SHAPE-CONTEXT.md`, `NOTES.md`
- `texts/`: the sources of the texts
- `scripts/`: `build-texts.py` builds the texts from the logs
- `lab/`: the scripts and logs of both runs
- `gh/DUPCHECK.md`: the duplicate check
- `queue/`: copies of the two items

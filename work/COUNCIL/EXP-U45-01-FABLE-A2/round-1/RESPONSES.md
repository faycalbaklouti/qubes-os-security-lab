# Round 1 (plan) responses, EXP-U45-01-FABLE-A2

Author: anthropic/claude-opus-5-5. Critics: openai/gpt-6.3-astra (5 blocking), gemini/gemini-4-neon (4 blocking), gemini/gemini-4-carbon (4 blocking). All three chose 1(a) and 3(a) and keep the tree.

Diff before and after this round: unchanged, tree 556e3130667b8ff311649dbd40667568057969b7, `git diff --shortstat 81a852b HEAD` = 2 files changed, 76 insertions(+), 39 deletions(-). Only the commit message changes (decision 2).

## gemini/gemini-4-carbon

- B1, fact placement: accepted. FACTS.md is rewritten after the new run, with a T tier for the bold Testing and verification spoiler. Rows 6 (table), 14 (untested scope), 15 (tests) and 16 (proof link) move to T. The visible grounds keep one short clause saying what was shown. Row 12 (shared prefix) leaves the visible text. Every evidence cell cites a log of the new run.
- B2, commit message: accepted in substance. Sentence 1 stays general, because the lookup runs for every caller. The dom0 scope moves to sentence 2, which says when the rules are granted. "That qube" stays the referent throughout, with no switching it/It. The consequence names dom0 and says the target is an existing qube outside the backup. Paragraph 3's last sentence is split in two. The body says "disposable" and keeps `DispVM` for the subject only. The checker runs on the new message.
- B3, test count: rejected as stated. `grep -c '^def test_' tests/qubes/test_proxy.py` gives 16 on main 81a852b and 18 on the branch, so "the other 16" was right. The text uses the number pytest collects in the new run.
- B4: accepted, point by point.
  - (1) Fedora 44 dependencies are already in hand: ansible 13.8.0, ansible-core 2.20.12 and their dependencies, plus qubes-core-admin-client and python3-qubesadmin 4.3.36 for fc44 from R4.3 current. Each is installed only where it is missing.
  - (2) A live failed-start check on qubesd 4.3.53 is added to the fix arm. The policy-setup failure rests on the in-process test (four arms) and on main's code, and the text says so. Row 12 is dropped from the visible text. The CLI suites are neither run nor claimed: `test_devices_assignment` detaches a dom0 PCI device, which must not happen on a shared bare-metal host.
  - (3) The arms run in this order: 1.4.3 as shipped, main (before), the fix, then main again (after the revert). The order is the same for the end-to-end run and for the two new tests.
  - (4) qubesd 4.3.55 is labelled as a source check of qubes-core-admin 3b2dcc1b, not a run.
  - (5) Shared host: `rpm -Va` before and after (diff empty), `rpm -qa` equal to the baseline, `/etc/ansible` back to its baseline (absent), and policy files, including `include/`, sha256-equal. `management_dispvm` is reset by a trap. One lock covers the whole session. The end-to-end qubes use their own `management_dispvm` property.
- NB1 to NB4: agreed. One commit, no version bump, tree unchanged; the trade-offs stay as planned; failed starts stay with qubesd, in one visible sentence that labels 4.3.55 a source check.
- NB5, antsibull-docs: rejected. The diff touches no DOCUMENTATION, EXAMPLES or RETURN block (its hunks cover the imports, `__init__`, the removed property, `_start_mgmt_disp_vm()`, `run()` and the tests), so the pages job reads the same YAML as on main.
- NB6, prose: (1) accepted: the precondition becomes "qubes-ansible installed in dom0, an optional package". (2) and (3) accepted. (4) accepted: QubesOS/qubes-mgmt-salt#50 is named as the open PR for qubesctl, not as a convention. (5) accepted: `Related to QubesOS/qubes-issues#11412` with no gloss, a blank line after every `</summary>`, and the model line from the transcripts.
- CHOICE: followed.

## gemini/gemini-4-neon

- B1: accepted, as Carbon B1. The CLI claim is gone.
- B2, the stand-in shows neither root in the target nor the target's variables: accepted. The backup's service stays benign. In its own qube it logs two things. The first is the dummy inventory value `example_var`, which it finds in the archive the proxy sent. The second is the output of `id -u`, run in the target through the `qubes.VMRootShell` rule the proxy granted. It then runs the template's service, so the play completes. No file in the target changes, and every observable is a line that is present or absent in each arm. The restored qube keeps the management template so the play still succeeds, which is the case a user is least likely to notice; the README says so.
- B3, failed-start check: accepted, as Carbon B4 (2). Fact 10 is narrowed to the in-process test and main's code.
- B4, arms and the installed package: accepted. The arms run in the order given above. pytest runs from `/usr/share/ansible`, using the installed qubes-ansible-tests, with no checkout in dom0. Each arm logs the path and sha256 of the `qubes_proxy.py` it imports.
- NB1, commit message: accepted, as Carbon B2, rewrapped with no orphan line.
- NB2, visible prose: accepted. The limitation sentence names no identifiers and says nothing like "this branch"; 4.3.55 appears only as a source check; the PR and its folds carry no KSM, host, Xen or lane names.
- NB3, teardown: accepted, as Carbon B4 (5).
- NB4, static checks: done.
  - `qubes-ansible-manage-policies` takes the disposable's name as its argument and the target from `QREXEC_REQUESTED_TARGET`. It never parses the name, and its removal regex escapes the full name.
  - `git grep dispvm_mgmt_name` on the branch finds nothing.
  - The 31-character target name has an alphanumeric 12th character.
  - The RPMs were built from a separate clone, so the checkout keeps tree 556e3130.
- CHOICE: followed.

## openai/gpt-6.3-astra

- B1, impact claims: accepted. The old table rows are not reused, and the new run reports four things separately:
  - the proxy selected the restored qube (banner and qube state);
  - dom0 granted that qube the root-shell rule (qrexec log);
  - the backup's own service ran and used that rule (its log shows `id -u` = 0 in the target);
  - the service saw the target's variables (the dummy value).

  The visible grounds claim only these.
- B2, baseline and revert: accepted. The order is as above, giving four observations, each with the package NVR and the sha256 of the imported file.
- B3, management qube: accepted in a smaller form.
  - A management qube is set up the way `ci/install_mgmtvm.sh` does it: its policy lines go into the include files and a `30-*.policy` file, all backed up and restored under the lock.
  - It runs one normal play through the proxy on a target it owns, once with main and once with the fix.
  - The full suite in a management qube stays with CI's r4.3:mgmtvm job.
  - If the setup fails on this host, the blocker is recorded and the Testing spoiler says so.
- B4, cleanup criterion: accepted: "successful runs leave no new management disposable or policy line". The restored qube's survival is checked separately, and the policy-setup failure (in-process test) and the failed start (live on 4.3.53) are reported apart.
- B5, host restoration: accepted, as Carbon B4 (5). Package freshness is recorded apart from the signature checks: dom0 runs R4.3 current (qubes-core-dom0 4.3.53), and current-testing has 4.3.55.
- NB1 and NB2: agreed.
- NB3, naming guarantee: accepted: "at most 31 characters".
- NB4, failed-start wording: accepted.
- NB5 and NB6, commit wording: accepted, as Carbon B2.
- NB7, placements: accepted.
- NB8, provenance: accepted. The signed R4.3 RPMs and the local builds are kept apart, and the README discloses the role-name mapping.
- NB9, one commit: agreed; it is a message-only change on the same tree.
- NB10, supersede the held item: agreed.
- CHOICE: followed.

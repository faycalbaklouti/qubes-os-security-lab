# Round 1 (plan): answers

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5. All three chose option A. Outcomes use the four classes of the council skill: fixed in the owner, fixed with a new branch (only if reproduced), out of scope (own tracker item), rejected.

`git diff --shortstat` against `main` 2e50777: PR head 8c44606 `23 insertions(+), 5 deletions(-)`; first draft of option A `9 insertions(+), 2 deletions(-)`; after this round `19 insertions(+), 2 deletions(-)`. The growth of 10 lines is one thing: the ten filter rules moved from one 407-character line to one rule per line (Gemini, point 4 below). No statement was added; the code lines went from 7 to 7.

## Blocking points

1. **Opus B1, GPT B1, Gemini B2: the revert arm expects a second import to remove an entry.** Accepted; the plan was wrong. `vgimportdevices` only adds (`tools/vgimportdevices.c`, `device_id_add`). Test plan changed: the official and the patched arm each start from the same disk state saved after stage 3. The revert arm and the import cases remove `/etc/lvm/devices/system.devices` before each run and say so. A separate run shows the limit: the patched `--finalize` on top of a file the official one wrote keeps the qube's entry. That limit goes into the fact list with the removal command (`lvmdevices --deldev`). No code for it.

2. **GPT B2: the `lvmconfig` test hides every failure.** Accepted, fixed in the owner, no new branch: `if ! lvmconfig --typeconfig current | grep -q global_filter`. The query now succeeds in both states (exit 0 with a stock lvm.conf and with the option set) and nothing is redirected. Checked on lvm2-2.03.25-4.fc41 in a Fedora 41 container: stock, "not set"; `global_filter` set, "set", also for an explicit `[ "a|.*|" ]`, which a comparison with the built-in default could not tell apart; only `filter` set, "not set". With an unparsable lvm.conf LVM prints its parse error, and the next two commands fail (`vgs` exit 4, `lvmdevices --refresh --update` exit 4), so the script stops in `error_handler`. Output: `scratch/lvmconfig-check3.sh` run, copied to the lane dir as `PR-26/checks/lvmconfig.txt`.

3. **GPT B3: `[ -n "$(vgs ...)" ]` reads a failed `vgs` as "no volume groups".** Rejected for this PR, class "present on `main` as well": the test is line 565 of `main`, and the patch only adds two fixed arguments to it. Capturing the output in an assignment would make every non-zero exit of `vgs` fatal under `set -e`, which is a behaviour change beyond the bug (C3.3) that I can't back with a reproduced failure. What the two new arguments can break is covered: a malformed `--config` value fails on every run, and the value is checked rule by rule against the R4.2 lvm2 patch (`check-filter.py`) and exercised in every lab arm. The pre-existing behaviour is recorded as `TRACKER-NOTE-vgs-status.md`.

4. **GPT B4: the branch without volume groups is not tested, and normal use has no baseline.** Accepted. Added: a fresh R4.3.2 Btrfs install (no LVM in dom0) with a qube whose loop-backed volume carries a PV, real `--finalize` with the official and with the patched package. The normal-use checks run on the official arm too, before sys-net's colliding write. The official fc41 and fc37 packages have the same payload as a rebuild of `main` 2e50777 with my build procedure (`build.log`: "identical payload").

5. **Gemini B1: dropping `--devicesfile ""` from `vgs`.** Accepted, kept. Reproduced on an R4.3 dom0 with lvm2-2.03.25-4.fc41 and an existing devices file (read-only query): `vgs --config 'devices/global_filter=...'` prints `Please remove the lvm.conf global_filter, it is ignored with the devices file.`; with `--devicesfile ""` it doesn't. A second `--finalize` is a normal case, so the option stays, with one comment sentence. The lab run covers an absent, an empty and a populated file (GPT NB3).

6. **Gemini B3: step 2 overstates the protection.** Accepted. The plan and the fact list now separate the header that is present when stage 5 runs from sys-net's writes after stage 5, and state that nothing filters between the stage 3 package swap and stage 5.

## Non-blocking points

7. Opus NB1, Gemini NB2, GPT ("nothing a qube can write"): the comment overclaims and has a possessive on a release name. Accepted: "Import only devices that the default global_filter of the R4.2 lvm2 package accepted (QSB-078), unless lvm.conf sets its own."
8. Gemini NB1: one rule per line. Accepted. Evidence of the maintainer's own layout: `lvm2-set-default-global_filter.patch` (qubes-lvm2 2a17e61) writes one rule per line in both places. LVM parses the multi-line value to the same setting (container check: "MULTI parses to the same value as the one-line R4.2 default"). Opus NB2 (don't describe it "as lvmconfig prints it"): accepted, the rules are copied from the patch and compared by script.
9. Opus NB3: is there a devices file before stage 5 (`lvm-devices-import.path`, `auto-import-rootvg`)? Accepted as a lab observation: `ls -l /etc/lvm/devices/` and `systemctl is-enabled lvm-devices-import.path` at the first R4.3 boot, and the `lvmconfig` result on the upgraded system. The fact list follows what the lab shows.
10. Opus NB4: Btrfs arm, `--assumeyes`. Btrfs arm added (point 4). Every run is unattended (`--assumeyes`); the interactive path isn't run, and the change adds no prompt.
11. Opus NB5, GPT NB4: the preference argument leaned on size statistics and on an inference from #22. Accepted: the plan keeps the linked evidence only (bf61bf1 and qubes-issues#9421 for the place, #15 for simple shell and arrays) and says the choice of A over B is an inference, not a recorded decision.
12. Opus NB6: the name `lvm_filter`. Kept: it holds the option that filters, like `qvm_shutdown_exclude` holds the options that exclude; same name in all three places.
13. Opus NB7, GPT NB4, Gemini (choice): the stage 3 to stage 5 gap. Accepted: one limit clause in the fact list and a direct question for marmarek (should stage 3 create the file as well?), plus the tracker note.
14. GPT NB1, NB6: placement and the rejected alternatives. No change asked.
15. GPT NB2: the plan's placeholder was not a reviewable filter. Accepted: the artifact of the next round is the real diff.
16. GPT NB5: option C mixed two things. Accepted: `--rootvg` matches the root volume group by ID, so a same-name group doesn't disturb it, but it imports no other group; import by pool name fails on a same-name group. Both drop a volume group that R4.2 could use.
17. GPT NB7: record templates, unattended runs, snapshot cleanup, second storage, own filter, file pool, repeated finalize; a repeat is "same device membership". Accepted in the test plan.
18. GPT NB8 to NB13 (wording of problem, limits and expected results). Accepted in PLAN.md and carried into FACTS.md: expected results are stated as observations to make, the two effects (trust decision, management failures) are kept apart.
19. Gemini NB3: the else branch and the templates covered. Accepted (points 4 and 17).
20. Gemini NB4: the security ground is the trust decision (dom0's LVM permanently reads metadata from a device a qube controls, the QSB-078 class); failing `qvm-create` and `qvm-start` are the observable. Accepted for the fact list.
21. Gemini NB5: `shellcheck qubes-dist-upgrade.sh scripts/*.sh` as in the guide, a commit message for option A, URLs. Accepted: the guide's command gives the same output on `main` and on the branch apart from line numbers; the commit message was rewritten from the final diff; links are in PLAN.md.

## Choice

Option A, as all three critics chose, with `--devicesfile ""` kept, the config test without redirection and the rules one per line.

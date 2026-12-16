# Council RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10, round 1 (prose, arkenoi/qubes-win-idd-driver), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: ai-gateway/gemini/gemini-4-neon | 4 cuts applied, 0 not found | - | - | 238 s |
| reader body.md: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 207 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10/round-1/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- DELETE ": `dom0/12-install-policy-tagged.sh` or `mgmt/10-win-idd-all.policy`, plus `dom0/15-install-window-screenshot-service.sh`"
- DELETE "It also allows `admin.vm.volume.CloneFrom` on that qube's volumes, but I didn't test that part."
- DELETE "With it, both calls on the unrelated qube were refused, and the screenshot service returned nothing for the dom0 window."
- DELETE "Tagging a qube the management qube created still worked, and so did a shell in it and a screenshot of a running qube's own window."

### Reader

1. This is a security bug report (pointing to PR #11 for the fix) about two flaws in our optional dom0 testbed scripts, not in the user `.noarch.rpm`. First, the qrexec policy in `dom0/12-install-policy-tagged.sh` and `mgmt/10-win-idd-all.policy` grants the management qube `admin.vm.tag.Set` on `@anyvm`, which lets a compromised management qube tag an unrelated qube with `win-idd-testbed` and run `qubes.VMShell` in it. Second, the title-matching fallback in `local.WinWindowShot` (`dom0/15-install-window-screenshot-service.sh`) can capture dom0 windows whose title contains the target qube's name whenever that qube has no mapped windows.

2. Only users who installed the optional testbed scripts in dom0 are affected (the user `.noarch.rpm` does not install them), under a threat model where the testbed management qube (`win-idd-mgmt`) is compromised. Today, that management qube can add `win-idd-testbed` (or any tag) to any unrelated qube via the `@anyvm` `admin.vm.tag.Set` rule and then open a shell in it via `qubes.VMShell`. Separately, when a target testbed qube has no mapped windows, the screenshot service linked at `dom0/15-install-window-screenshot-service.sh` falls back to title matching and returns PNGs of any dom0 window whose title includes the qube's name.

3. The text only describes PR #11 briefly: it restricts the management qube so it can set only the `win-idd-testbed` tag and only on qubes it created, and it removes the title fallback from the screenshot service. It does not state which files PR #11 edits, what exact qrexec policy syntax it uses, or whether it also changes the sibling `@anyvm` tag rules (`Remove`, `List`, `Get`) or the existing wildcard `admin.vm.tag.Set` lines in `mgmt/10-win-idd-all.policy`.

4. Not stated. The text does not say why PR #11 keeps self-tagging on qubes created by the management qube instead of removing `admin.vm.tag.Set` from policy altogether, nor why it deletes the title fallback outright rather than narrowing it (for instance, noting that the script header already marks that fallback as unverified and never observed).

5. Before merging PR #11, I would check or ask:
   - Whether both `dom0/12-install-policy-tagged.sh` and `mgmt/10-win-idd-all.policy` are updated consistently, and what happens to the companion `@anyvm` rules (`admin.vm.tag.Remove` and `admin.vm.tag.List` in `12-install-policy-tagged.sh`, plus `admin.vm.tag.Get` in `10-win-idd-all.policy`). Leaving `admin.vm.tag.Remove` on `@anyvm` still lets a compromised management qube strip tags from unrelated qubes. I would also check the earlier wildcard `admin.vm.tag.Set` and `admin.vm.tag.Remove` rules for `@tag:created-by-win-idd-mgmt`, `@tag:win-idd-testbed`, and `@tag:qwt-bench` in `mgmt/10-win-idd-all.policy`, since first-match evaluation there would still allow arbitrary tags on already-tagged testbed qubes unless narrowed too.
   - Whether `dom0/12-install-policy-tagged.sh` keeps using its `$DEV` argument rather than hardcoding `win-idd-mgmt` in the created-by tag, and whether the exact Qubes 4.3 qrexec policy argument restriction for `win-idd-testbed` actually lets newly created qubes be tagged while blocking other tags and unrelated qubes.
   - Whether any script in `mgmt/` or `tools/` breaks under the tighter policy, such as anything that adds `qwt-bench` or another tag, or runs `qvm-tags` against a test qube originally created in dom0 (which would not have the created-by tag). I would also note that the suggested workaround of simply deleting the `@anyvm` `admin.vm.tag.Set` line breaks `mgmt/clone-guest.sh` and `mgmt/clone-to-template.sh` on setups that only ran `dom0/12-install-policy-tagged.sh`, because that file has no created-by rule yet.
   - Accuracy and completeness on the second bug: the prose calls `local.WinWindowShot` "the screenshot service" even though `dom0/` has four screenshot services (`04`, `07`, `15`, `19`), omits reproduction steps for this second bug, and inaccurately claims the fallback "doesn't check `_QUBES_VMNAME`". In `dom0/15-install-window-screenshot-service.sh`, Pass 2 explicitly checks that `_QUBES_VMNAME` is empty (which excludes other qubes' windows); the real bug is that dom0's own windows have no `_QUBES_VMNAME`, so matching empty-owner windows by title catches dom0 windows. In PR #11, I would verify that removing Pass 2 also updates the header comments and the no-match stderr text in `dom0/15-install-window-screenshot-service.sh`, and check that no agent-less boot or recovery window ever lacked `_QUBES_VMNAME` in practice.
   - How this interacts with `local.WinFullScreen` (`dom0/07-install-fullscreen-screenshot.sh`), which both policy files still allow and which captures the entire dom0 desktop whenever the notification guard passes. Fixing `local.WinWindowShot` still matters because its documented contract is per-window capture only, but I would verify the PR does not imply `win-idd-mgmt` cannot screenshot dom0 windows when `07` is also installed, and that the comments in `dom0/12-install-policy-tagged.sh` explaining why `@anyvm` was intentional are updated.
   - The actual PR #11 diff and post-fix test results against current `main` (`57e60883`), since this text only points to PR #11 and notes the tests ran on `6fc67415` with no manual re-run.

6. Sentences I skimmed or would have skipped:
   - "The user `.noarch.rpm` doesn't install them." (Redundant after "optional testbed scripts in dom0", and I already know what the RPM installs.)
   - "I tested on Qubes OS 4.3.2 using main at `6fc67415`." (Metadata I gloss over on a first pass, especially with a different `main` commit given below.)
   - "The management qube tagged an unrelated qube, then opened a shell in it." (Repeats the opening sentence and is repeated again in item 1 and the reproducer.)
   - "The screenshot service also returned a [PNG of a dom0 window](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/arkenoi__qubes-win-idd-driver__11/png/base-C1-captured-dom0-window.png)." (Repeats the opening sentence; inspecting `dom0/15` already makes the bug clear without opening an external PNG.)
   - "There are two bugs:" (Filler transition line.)
   - "Both lines are unchanged on current main (`57e60883`)." (Once I open the linked lines on `main`, I verify that directly.)
   - "Expected: both calls are refused." (Obvious from the two-line reproducer and earlier summary.)
   - "Actual: both calls are allowed, and `id` runs in the unrelated qube." (Already stated twice earlier in the post.)
   - "Until this is fixed, you can delete the `@anyvm` `admin.vm.tag.Set` line from the installed policy." (Workaround advice for my own optional dev scripts is not what I need when PR #11 is already linked right below.)
   - "While the screenshot service is installed, don't keep dom0 windows open whose title names a testbed qube." (Same reason.)
   - "Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/538c83c044c5158cf0adcac72f94a49eb42a9aa5/proofs/arkenoi__qubes-win-idd-driver__11/README.md)." (I would open PR #11 directly rather than reading an external proof page unless something in the PR looked suspicious.)

7. There is no "Testing and verification" collapsed section in this text; the only collapsed section is "Decisive lines from run.log". I would not open "Decisive lines from run.log" on first read. Both bugs are immediately clear from reading a few lines of `dom0/12-install-policy-tagged.sh`, `mgmt/10-win-idd-all.policy`, and `dom0/15-install-window-screenshot-service.sh`, so I do not need a log snippet to be convinced the issue is real, and a generic label like `run.log` does not tell me whether it covers Bug 2 (which has no reproducer above) or post-fix checks on PR #11. I would skip expanding it here and go straight to PR #11 to read the diff and its verification.

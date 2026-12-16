# Council RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102, round 3 (prose, QubesOS/qubes-mgmt-salt-dom0-virtual-machines), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: ai-gateway/gemini/gemini-4-neon | 8 cuts applied, 0 not found | - | - | 327 s |
| reader body-r1.md: ai-gateway/gemini/gemini-4-neon | ok | 1 | not stated: 3 | 172 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 3, so hold the item for the orchestrator with the reader's gaps.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102/round-3/cut-body-r1.md` (8 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Nothing removes the entries for the other value, "
- DELETE "The same happens if you remove the qube with `qvm-remove`, as the revert steps say, and set it up again with `ro`."
- REPLACE "With this change, the state appends the entries for the value that pillar sets and removes the qube's entries from the other file." WITH "reword as a shorter direct imperative sentence without the self-referential lead-in, keeping the same append-and-remove behaviour"
- DELETE "In that case a new setup still gets no global permissions, as on `main`."
- DELETE "The two include files also hold entries of other qubes and the user's own rules. So "
- DELETE "A hand-written line identical to one of them is removed too, and other lines stay."
- REPLACE "The script sets up `sys-gui` with `rwx`, lowers it to `ro`, applies the state, and then calls dom0 from `sys-gui`." WITH "reword using plain words for the qube or permission modes, or split into two short sentences, so no sentence carries more than two code names and the qube name is not repeated"
- REPLACE "They cover a new `rwx` setup, a dry run, a second run with the pillar unchanged, removing the key, another value, a disabled pillar top and `ro` back to `rwx`." WITH "shorten by describing the permission modes in plain words where needed so the sentence carries at most two code names while keeping all covered test cases"

### Reader

1. This PR aims to fix a bug in the GUI domain Salt state (`qvm/template-gui.jinja`) where lowering a qube's `admin-global-permissions` pillar from `rwx` to `ro` or removing it leaves old `admin-global-rwx` entries behind in dom0 because the state only appends. The change is meant to remove stale `admin-global-*` policy lines when the pillar changes or is unset, removing only lines in the exact form the state writes. However, the PR description is broken because the sentence meant to describe the main `ro`/`rwx` behavior was replaced by a pasted editing instruction.

2. Today, the Salt state only appends entries to `admin-global-ro` or `admin-global-rwx`, so when a user lowers a qube's global permissions in pillar from `rwx` to `ro` or removes the setting and reapplies the state, Salt reports success while the old `rwx` entries remain in dom0. That leaves the qube with global write access to the Admin API (the text notes `sys-gui` could still create a qube and set a global property after switching to `ro`). This affects users who run what the text calls an "interface qube" (the example is `sys-gui`, though the text does not name `sys-gui-gpu` or `sys-gui-vnc`) and lower or remove its global permissions in pillar, exposing dom0 if an attacker controls that qube.

3. For the `ro` and `rwx` settings themselves, not stated: the sentence that should describe the change was overwritten by a leaked editing instruction ("reword as a shorter direct imperative sentence without the self-referential lead-in, keeping the same append-and-remove behaviour"), which only hints at append-and-remove behavior without saying what is appended or removed in each case. What the text does state is that if pillar sets neither `ro` nor `rwx` (no key, another value, or a disabled pillar top), both sets of entries are removed, and that the state removes only lines in the exact form it writes, whoever added them. Which files or Salt state functions are changed is not stated.

4. Not stated. The text notes the exact-line removal rule and the neither-`ro`-nor-`rwx` fallback, but gives no rationale for modifying the shared `admin-global-*` include files in place over another mechanism, for deleting matching lines whoever added them, or for silently removing both sets on an unrecognized pillar value.

5. Before merging, I would check and ask about the following:
- Fix the PR description: remove the leaked editing instruction, fix the broken punctuation and lowercase sentence starts, actually state what the change does for `ro` and `rwx`, and use standard Qubes terminology (GUI domain / GuiVM instead of "interface qube").
- Inspect the Salt diff in `qvm/template-gui.jinja`: verify which Salt state function deletes the lines, that it does not fail or create empty files with wrong permissions when `admin-global-ro` or `admin-global-rwx` does not exist yet, that it is idempotent on re-runs, that it does not break on special characters in `vmname`, that it leaves comments and other qubes' rules untouched, and that switching `ro` to `rwx` also cleans up `admin-global-ro`.
- Reconcile the disabled-pillar behavior and the upgrade note: `pillar/qvm/sys-gui.sls` sets `admin-global-permissions: 'rwx'` by default, so telling users who lowered or removed permissions to reapply "with its pillar enabled" would re-grant `rwx` if they had disabled the stock pillar top. I would also ask whether stripping exact-format manually added lines when the pillar top is disabled, and silently removing all global permissions on a typo/unknown pillar value instead of failing, are intended.
- Check related states in this repo: `qvm/sys-audio.sls` assumes `sys-gui` has `admin-global-rwx` when `sys-audio` is `sys-gui` and appends to `admin-local-ro`, and `qvm/template-gui.jinja` also appends to `admin-local-rwx`. I would check whether any other state relies on the old behavior or needs a matching fix.
- Check test coverage and target release: the opening paragraph cites the stock Qubes 4.3.2 package (4.3.19-1), while the collapsed trace labels cite a 4.4.0 RPM on 4.3.2 and only list `rwx` to `ro` plus an unchanged reapply. I would check whether the unset/other-value/disabled-pillar path, `ro` to `rwx`, missing policy files, and `sys-gui-gpu`/`sys-gui-vnc` were tested, and whether a `release4.3` backport is needed.

6. Sentences I skimmed or would have skipped:
- "I showed this on Qubes OS 4.3.2 with the stock package (4.3.19-1): `sys-gui` created a qube and set a global property after the change to `ro`." (Once I know `admin-global-rwx` lines stay behind, the consequence is obvious, and verification details belong in the collapsed testing section.)
- "so the `rwx` entries stay in dom0 while Salt reports success." (Repeats what the first paragraph and previous clause already established.)
- "If you already lowered the permission, apply the state once more after updating, with its pillar enabled." (User-facing post-upgrade advice rather than information needed to review the patch.)
- "Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand." (Normally skimmed as disclosure boilerplate, though the final clause stands out once noticed.)

7. Yes, I would open "Testing and verification" (after looking at the diff). Normally a small Salt state fix is quick to judge from the diff alone, but here the leaked editing prompt, broken formatting, and the note that nothing was checked by hand lower confidence in the PR. In addition, the visible summary mixes Qubes 4.3.2 (4.3.19-1) with `4.4.0 RPM` trace titles, and the three trace summaries only mention `rwx` to `ro` and an unchanged reapply, so I would open "Testing and verification" to see what was actually tested and whether the unset-pillar, `ro`-to-`rwx`, and missing-file cases were covered at all.

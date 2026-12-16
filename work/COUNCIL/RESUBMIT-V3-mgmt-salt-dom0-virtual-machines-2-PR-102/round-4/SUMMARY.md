# Council RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102, round 4 (prose, QubesOS/qubes-mgmt-salt-dom0-virtual-machines), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 40 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-2-PR-102/round-4/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker who controls an interface qube" WITH "An attacker controlling an interface qube"
- REPLACE "This happens when the user changes them from `rwx` to `ro` or removes the setting, then applies the state again." WITH "The user switches from `rwx` to `ro` or removes the setting, then reapplies the state."
- REPLACE "I showed this on Qubes OS 4.3.2 with the stock package (4.3.19-1): `sys-gui` created a qube and set a global property after the change to `ro`." WITH "On Qubes OS 4.3.2 with the stock package (4.3.19-1), `sys-gui` created a qube and set a global property after the change to `ro`."
- REPLACE "With this change, the state appends the entries for the value that pillar sets and removes the qube's entries from the other file." WITH "The state now appends the entries for the configured value and removes the qube's entries from the other file."
- REPLACE "both sets of entries are removed." WITH "the state removes both sets."
- REPLACE "The script sets up `sys-gui` with `rwx`, lowers it to `ro`, applies the state, and then calls dom0 from `sys-gui`." WITH "The script sets up `sys-gui` with `rwx`. It switches to `ro`, reapplies the state and calls dom0 from the qube."
- REPLACE "With this commit, the lines were removed, the read calls still worked and dom0 refused both write calls." WITH "With this commit, the lines disappeared, reads still worked and dom0 refused both writes."
- REPLACE "I only rendered `sys-gui-gpu` and `sys-gui-vnc` and didn't set them up." WITH "I rendered `sys-gui-gpu` and `sys-gui-vnc` without setting them up."
- REPLACE "Regression: this commit, the state applied again with the pillar unchanged" WITH "Regression: this commit, state reapplied with unchanged pillar"

### Reader

1. Lowering an interface qube’s global Admin API permissions in pillar leaves its old write access in place. This change makes the Salt state remove obsolete permissions when the user reapplies it.

2. Users who switch an interface qube from `rwx` to `ro` or remove the setting still leave it with global write access. An attacker controlling that qube can still create qubes and change global properties in dom0.

3. The state adds the configured permissions and removes matching entries from the other file. If neither permission is configured, it removes matching entries from both files.

4. Appending entries alone cannot revoke earlier grants. Matching only the exact lines the state writes limits what gets deleted, although identical manually added entries are also removed.

5. Is deleting identical manually added entries intentional? Is disabling the pillar top supposed to revoke existing grants? I’d also check both directions of the permission switch, removal of the setting, and preservation of other qubes’ entries.

6. I skimmed these two sentences:
   > The user switches from `rwx` to `ro` or removes the setting, then reapplies the state.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 in a virtual machine, with nothing checked by hand.

7. Yes. I’d want to see that the formerly permitted writes actually fail after the change and that read access still works. I’d also check how the 4.4.0 RPM tests relate to the stock 4.3.19-1 reproduction.

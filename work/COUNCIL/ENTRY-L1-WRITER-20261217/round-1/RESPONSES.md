# Round 1 responses (plan, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

Critic: openai/gpt-6.3-astra (actual gpt-6.3-astra), ok, 3 blocking points, "blocks submission". Every point is answered below; the choice is recorded at the end of PLAN.md.

## Blocking

1. D2/D4, "the same for the GUI qube itself and with `ro`" overstates the evidence. Accepted. The `ro` part of the run tried only the assignment to the displayed qube (log lines 151-157); the self-assignment and the three property changes ran only without the key (lines 80-86, 99-109). The text now says: both setups accepted the assignment to the displayed qube, and without the key the interface qube also assigned the device to itself and changed the displayed qube's settings.

2. D4, Expected treats both setups as having the same documented intent. Accepted. The #11323 answer covers a disabled `admin-global-permissions`; the GUI domain page (gui-domain.rst line 9) speaks of `ro` only as global permissions. Steps, Expected and Actual are now about the key-absent setup, with Expected quoting #11323 as its source. `ro` appears as an observation, and the question asks whether the same limits should apply to it.

3. D5, the "tested workaround". Accepted. Part 3 is a control: the global lines were cleared, the two local lines moved by hand, and no GUI session ran with the change. The text describes it as a control run: it refused the assignment and the property change, it also refused `admin.vm.Shutdown`, and the formula's `file.append` writes the two lines back when the state runs again. It is not offered as a workaround.

## Non-blocking

1. Routing. Agreed, no change: a separate `[sec:low]` issue, the Bug report template, no patch before the maintainers choose, no @ben-grande mention.
2. D1, "still" and "its qubes". Accepted with one change: "Limited sys-gui can assign dom0 PCI devices to the qubes it displays [sec:low]". "dom0" stays, because it names the boundary #11323 drew ("Assigning devices is inherently privileged operation"). The self-assignment moves to Actual.
3. D2, one long first sentence. Accepted. The grounds come in short sentences: the attacker and the effect, then what "limited" means and that the shipped `rwx` pillar gives full control by design, then what was shown, then the difference from #11416.
4. D3, terms. Accepted. The glossary calls it "interface qube" and lists "GUI domain" as outdated (qubes-doc 43dfee9c, glossary.rst lines 148-154), so prose says "interface qube" and "app qube"; `sys-gui` stays as the qube's name. The formula version goes under Qubes OS release.
5. D4, actor and result. Accepted: "dom0 accepted the assignment and saved it in `qubes.xml`", and the next sentence says the qube was never started, so no device was passed through.
6. D5, mechanism. Accepted. One permalink to the two local lines, the shutdown refusal for the trade-off, and the open question "Which local operations should a limited interface qube keep?" without a proposed policy layout. The lifecycle classification stays on the proof page only. The Salt PR is written in full (QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102), since a bare #102 on qubes-issues would link the wrong item.
7. D6, folds. Accepted: the bold Testing and verification spoiler, one plain fold with both original setups side by side, one plain fold for the control. The spoiler names the shared-policy test qube and the untested GPU and VNC variants.
8. D7, exclusions. Agreed, no change.
9. D8, disclosure. Partly accepted. It stays one sentence and uses plain verbs instead of role names ("found the bug", "reproduced it", "reviewed the text"). It keeps the model names: the brief asks for "the one-sentence disclosure naming every model", and the user's standing rule of 14 Dec is "always disclose fully which models used for all steps in all issue/PRs". The per-step table is on the proof page as well.

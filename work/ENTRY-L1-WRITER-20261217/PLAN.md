# Plan: issue for the limited GUI domain's local write rights on QubesOS/qubes-issues

## Problem
A GUI domain set up in the limited mode a maintainer described on #11323 (no `admin-global-permissions` key), or with `ro`, still gets `include/admin-local-rwx` for itself and the qubes it displays, from `qvm/template-gui.jinja` lines 55-61. On bare-metal 4.3.2 with stock packages it assigned one of dom0's PCI devices to a displayed qube and to itself, and changed the displayed qube's properties, while global and out-of-scope calls were refused. The text is one short `[sec:low]` issue that asks the maintainers which local rights the limited mode should grant.

## Already decided elsewhere (not reopened)
- Kind `sec:low`, a new qubes-issues issue naming #11416, Salt #102 and #11323, Bug report template, no PR before the maintainers choose the rights: the independent priority verdict. No @ben-grande mention (8 of 12 recent commits on the macro are Marek's; not a disposable topic).
- Duplicate check clean (logs/dup-check.log). The proof folder holds the second-family run verbatim.

## Decisions, options, trade-offs, maintainers' preference
D1. Title. A: "Limited sys-gui can still assign dom0 PCI devices to itself and its qubes [sec:low]" (the maintainer's own term "limited sys-gui", the effect a user meets, no identifier). B: "Limited GUI domain keeps admin-local-rwx and can assign dom0 PCI devices [sec:low]" (verifier's draft: names the cause, an identifier). C: "sys-gui without admin-global-permissions can still assign dom0 PCI devices [sec:low]" (exact precondition, but leaves out `ro`). Prefer A: D3.3 asks for the thing and the symptom without code names, and #11416's accepted title has the same shape.
D2. Brief summary. A: the four grounds in sentence 1 (attacker controls sys-gui; through the Admin API it assigns dom0's PCI devices to itself or the qubes it displays and changes their settings; precondition: the limited setup of #11323 or `ro`), then who is affected (opt-in, the GPU and VNC variants), what was shown, and one sentence on how it differs from #11416. B: grounds only, with the #11416 difference under Additional information. Prefer A: a reader who sees "sys-gui" and "permissions" will ask "isn't this #11416?" first, so that answer belongs in the summary (D4.1 grounds first, D3.8 one problem).
D3. Steps. A: the steps as run, with the throwaway qubes renamed by role (`test-gui`, `work`): a one-line state that calls the installed `gui_common()`, two `qvm-create`, the payload built in dom0 with `qubesadmin`, the call from the GUI qube, the `qubes.xml` check. B: the full `qvm.sys-gui` formula with the key removed (closer to what users do, but never run as written). Prefer A (D3.5: run them as written); the spoiler says the full formula and a session weren't run.
D4. Expected and Actual. Expected: dom0 refuses, with its source: the #11323 sentence quoted (D3.6). Actual: `0`, saved in qubes.xml; the same for the GUI qube itself and with `ro`; calls outside its qubes refused.
D5. Additional information, short bullets: cause (permalink to lines 55-61; the key only picks lines 63-83; every local write call, device ones included, goes to that file; device calls check only the receiving qube); difference from #11416/#102 if not in the summary; the design question as a direct question with the tested trade-off (part 3: `admin-local-ro` also refuses `admin.vm.Shutdown`; Start, Pause, Kill are local execute calls too, permalink); a tested workaround with its cost; `Related to #11323`.
- Option: offer a PR once they choose. Rejected: T4 (no offers or conditions); the question is enough.
- Option: propose one design (admin-local-ro plus the lifecycle calls in 50-gui-<name>.policy when the key isn't `rwx`). Keep it as the one example inside the question, so the maintainers can answer yes or name another set.
D6. Evidence. Bold "Testing and verification" spoiler: where (bare-metal 4.3.2, stock packages), what the GUI qube is (plain AppVM with the formula's policy), the three parts, what wasn't shown, the name mapping, the proof link. Plain folds, decisive lines only: (1) without the key, (2) with `ro`, (3) the control with `admin-local-ro`. Alternative: one fold for parts 1 and 2. Prefer three short folds, one per run that decides something.
D7. Left out: the redundant `keyboard-layout` line in 50-gui (a guess about intent), the backup-restore tag PR, the global read calls (advisory 89), how the bug was found, the duplicate-check details, model narration.
D8. Disclosure: one sentence naming finder, tester, priority judge, writer and critic, "with no step checked by hand".

## Choice
After round 1 (GPT 6.3 Astra, 3 blocking points; answers in council round-1/RESPONSES.md):
- D1: "Limited sys-gui can assign dom0 PCI devices to the qubes it displays [sec:low]"; the self-assignment goes to Actual.
- D2 A in short sentences: attacker and effect; what "limited" means and that the shipped `rwx` gives full control by design; what was shown; the difference from #11416 and the Salt PR written in full.
- D3 A, with "interface qube" and "app qube" in prose (glossary) and role names `test-gui` and `work`.
- D4: Steps, Expected and Actual about the key-absent setup; Expected quotes #11323; Actual says dom0 accepted and saved the assignment, the self-assignment and the settings changes in that setup, and `ro` accepting the assignment to the displayed qube.
- D5: cause with one permalink; the open question "Which local operations should a limited interface qube keep?", plus whether `ro` should be limited the same way; part 3 described as a control run (refused the assignment, the property change and Shutdown; the formula writes the lines back), not as a workaround; `Related to #11323`.
- D6: bold spoiler, one plain fold for both original setups, one for the control.
- D7 unchanged; D8 one sentence with plain verbs that names every model.

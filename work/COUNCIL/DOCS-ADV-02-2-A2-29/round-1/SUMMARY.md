# Council DOCS-ADV-02-2-A2-29, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 29-LOW-OPTIN-gui-agent-sys-gui-clipboard-and-window-flags-overflows.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 42 s |
| reader 29-LOW-OPTIN-gui-agent-sys-gui-clipboard-and-window-flags-overflows.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 29-LOW-OPTIN-gui-agent-sys-gui-clipboard-and-window-flags-overflows.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-29/round-1/cut-29-LOW-OPTIN-gui-agent-sys-gui-clipboard-and-window-flags-overflows.md` (20 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "With a separate GUI qube, a compromised GUI qube can make the GUI agent inside another qube overflow a heap buffer through the clipboard and a stack buffer through window flags." WITH "A compromised GUI qube can trigger a clipboard heap overflow and a window-flags stack overflow in another qube's GUI agent."
- REPLACE "Default installations, where dom0 is the GUI domain, are not affected." WITH "Default installations use dom0 as the GUI domain and are unaffected."
- REPLACE "This is not a security vulnerability under the Qubes threat model, because in the current design the GUI agent in a qube trusts the GUI daemon." WITH "Qubes currently treats this as hardening because the GUI agent trusts the GUI daemon."
- DELETE "It is still worth fixing as defence in depth."
- REPLACE "Outside: the GUI agent trusts the GUI daemon by design. Matters only in opt-in `sys-gui*` setups." WITH "Outside: the agent trusts the daemon. Only opt-in `sys-gui*` setups are affected."
- REPLACE "A patch in this repository for `main` and `release4.3`" WITH "Local patch for `main` and `release4.3`"
- REPLACE "The GUI agent takes the length of incoming clipboard data from the GUI daemon with no upper bound." WITH "The GUI agent accepts any clipboard length from the GUI daemon."
- REPLACE "it allocates 2 to 4 GiB, reads nothing into it, and puts uninitialized heap memory of the qube onto the qube's X11 clipboard." WITH "it allocates 2 to 4 GiB, reads nothing and puts the qube's uninitialized heap memory on its X11 clipboard."
- REPLACE "The agent keeps a window's state in a 12-entry array, but it reads up to 10 existing atoms and can then append 3 flags, which writes 8 bytes past the array." WITH "The agent can read 10 existing atoms and append 3 flags to a 12-entry window-state array, writing 8 bytes past it."
- REPLACE "It also doesn't check the type and format of the property it reads." WITH "It also skips the property type and format checks."
- REPLACE "Code locations and the exact arithmetic of both bugs" WITH "Code locations and arithmetic"
- REPLACE "Both bugs were found by source verification of upstream `qubes-gui-agent-linux` (`4.4.2`, `gui-agent/vmside.c` and `gui-agent/txrx-vchan.c`)." WITH "Source reviewed: upstream `qubes-gui-agent-linux` 4.4.2."
- DELETE "The boundary these bugs cross exists only in opt-in `sys-gui*` setups."
- REPLACE "A separate check asked whether these two bugs give a compromised GUI domain control of an instruction pointer (`PC`) in the qube. In the tested cases they don't, before or after the fix (`PC_CONTROLLED = 0`)." WITH "In the tested cases, neither bug gave a compromised GUI domain control of the qube's instruction pointer before or after the fix (`PC_CONTROLLED = 0`)."
- REPLACE "What the check found for each bug, the proof files and the command to re-run it" WITH "Results by bug, proof files and rerun command"
- REPLACE "The proof covers these GUI-agent bugs together with related audio and notification bugs." WITH "The proof also covers related audio and notification bugs."
- REPLACE "For the other bugs of the proof:" WITH "Other bugs in the proof:"
- REPLACE "To re-run it from a clone of this repository:" WITH "To rerun from a repository clone:"
- DELETE "The earlier patch 24 is WITHDRAWN, because it omitted property type, format and item-count validation."
- REPLACE "The ledger with the finding IDs, and the source review (links)" WITH "Finding IDs and source review"

### Reader

1. The advisory describes two memory corruption bugs in the Linux GUI agent that a compromised GUI qube can trigger in another qube. Qubes considers these hardening issues because its current security model trusts the GUI daemon.

2. Users who opt into `sys-gui`, `sys-gui-gpu` or `sys-gui-vnc` can have memory corrupted in qubes that use that GUI domain, including `vault` and `work`. The clipboard bug can also expose uninitialized memory on the affected qube's own clipboard. Default installations are unaffected. The tests did not demonstrate control of the instruction pointer.

3. The replacement patch limits clipboard lengths, validates the X11 property's type and format, and safely handles arbitrary numbers of window-state atoms. Local patches are available for `main` and `release4.3`.

4. The previous patch missed property validation and item counts. The replacement addresses those omissions while preserving existing window-state atoms.

5. I'd check whether the replacement also validates the window ID, since the advisory identifies that omission but doesn't say whether the fix covers it. I'd also ask which clipboard cases were tested in a live qube and whether normal clipboard transfers still work on both branches. The live result quoted here covers window flags only.

6. I would have skimmed these sentences:

   - “If you use `sys-gui*`, keep high-trust offline qubes such as `vault` on dom0 as their GUI domain until the fix is installed.” (Second occurrence.)
   - “This audit's only pull request in `qubes-gui-agent-linux` is #280, a performance change (list of submissions).”
   - “The Windows pull request that omeg reviewed, `qubes-gui-agent-windows#16`, is a different fix for keycodes.”
   - “He approved it on 10 December 2026, and it is still open.”
   - “On 12 December 2026 the file name changed from `29-HIGH-OPTIN` to `29-LOW-OPTIN`, and the rating to LOW hardening, because in the current Qubes design the GUI agent trusts the GUI daemon.”

7. There is no collapsed “Testing and verification” section. The visible “Fix and how it was tested” section gives the headline results. I'd open the linked test log and live trace to check exactly which cases passed and which were exercised on a live system.

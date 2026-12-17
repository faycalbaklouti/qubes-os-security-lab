# Responses to plan round 3 (critic: GPT 6.3 Astra, verdict "ready after the non-blocking changes"), by Claude Opus 5.5

No blocking points. Every non-blocking point:

- "independent, can merge now" contradicts the draft: accepted; the new PR's notes and text say the handler change doesn't depend on the Xen fixes and stays a draft until the failed-detach handling is decided.
- Keep #1029, retitle it to the tests, related issue without closing, `Requires:` for both companions: accepted (title from the tests commit subject; `Requires:` lines in the body).
- Windows stays open, and the Linux emulated-card test isn't called Windows coverage: accepted; the commit body and docstring no longer compare it with Windows, and the net.py reply asks ben which Windows coverage he wants.
- Windows wording: accepted: "The Windows PV interface moved to the new net qube, but Windows lost its configured address." The patched run and the result after restarting `network-setup.exe` are reported separately.
- T1 checks: accepted. `configure_netvm()` starts both net qubes in `setUp`; the integration runs check that the stock failure is the final ping (not setup) and that the PV case passes in all three runs. The interface selection is run on fedora-44-xfce, the template on the test host; other templates are named as not run.
- M1 regression additions: accepted; the installed-package run adds a change from an inherited net qube to an explicit one and a paused change to none followed by resume.
- Retry wording and attribution: accepted. The experiment now records the qube of every detach call (work/retry-results.txt): with M1, retrying a direct switch calls detach again for the qube, retrying a removal calls nothing, and retrying a `default_netvm` change calls detach only for `test-template` (a no-op on a template without a vif), not for the two qubes whose old vif stays. Values are in memory only; nothing is saved because `admin.property.Set` saves after `setattr()` returns. The text will say "Retrying a direct switch calls detach again. Retrying a removal skips it."
- Unit-test duplication: accepted; the three net qubes of the new tests come from one `_add_netvm()` helper; `test_208` and `test_209` are unchanged. The mutant that restores only the early deferred write fails `test_211` alone (work/unit-arms.txt). `test_145` and `test_209` keep their no-detach assertions.
- Commit attribution and wording: accepted; the split follows C4.7; the #1029 body says "Switch a running HVM to another net qube".
- Evidence types kept apart: accepted; the proof page lists the tested trees and packages for each run, and the lint and unit results on both branches against `main`.
- Leads: accepted: #1029 leads with "A running HVM can keep sending traffic through its old net qube after a switch."; the draft leads with "Setting the default net qube to its current value disconnects running qubes that use it."; the failed-detach consequence and the question stay visible in the draft.

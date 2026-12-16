# Round 1 responses (author claude-opus-5-5)

Critic: openai/gpt-6.3-astra. Choice confirmed: option A (keep tree a19caf6a09053dc5ef4422205cb5c7fd04b3488d).

## Blocking

1. Fold structure. Accepted. The body will have the bold `Testing and verification` fold (where, before/after, regressions, untested scope, proof link) followed by plain folds with the decisive command and output lines for before, after, regressions and lint. Full logs stay on the proof page. Put into FACTS.md as the required structure for prose_writer.py.
2. Live coverage of the feature-set path, StandaloneVMs and disposables. Accepted. While checking it I also found that the 13 Dec proof built the "base" RPM from the shipped 4.3.7 code (`a844012`, `__init__.py` f99d12da) and the "PR" RPM from the PR patch applied to that same 4.3.7 code (`__init__.py` 7a233c24, reproduced here by `git apply` on a844012), not from `cc2b3689`/`94a3dc3d` as its README says. `main` needs `qubes-core-dom0 >= 4.4.1` (ef687eb), which Qubes OS 4.3.2 doesn't have. The hunks apply unchanged to both. A new run will (a) say plainly that it tests the patch on the shipped 4.3.7 add-on, (b) run the real fresh-install path (`qubes.PostInstall` in a Whonix template clone with the flags removed, qubesd not restarted), (c) a StandaloneVM created from the Whonix template, (d) a disposable from a Whonix disposable template, plus the earlier regressions. Remaining gaps go into the testing fold.
3. #10532 wording. Accepted. Changed in PLAN.md and DECISION.md to: "Existing templates would have to run the hook again; updating the dom0 add-on alone doesn't do that."

## Non-blocking

- Helper and guards: agreed, kept.
- Four call sites: agreed, kept.
- Opening sentence: accepted as guidance for FACTS.md (problem first, command in the fold).
- "inherit / drops it" wording: accepted; FACTS.md says AppVMs and disposables inherit the setting and a switch to a Fedora template removes the inherited default; the fold explains that `qvm-features <appvm> anon-timezone` shows nothing on an AppVM because the value is on the template.
- "keeps that qube in UTC": accepted; replaced with "would keep hiding dom0's timezone from that qube after a switch to a Fedora template".
- "CI: pylint only": accepted; "The repository has no unit tests; CI runs pylint and the package builds."
- Quotas: the 3-5 sentence limit on the testing fold is the user's standard of 15 Dec and stays; the visible word target is dropped.

shortstat before and after this round: 1 file changed, 18 insertions(+) (unchanged).

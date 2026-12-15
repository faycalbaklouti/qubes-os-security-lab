# STYLE-PROSE-DOCS-SEC: writing norms for Qubes doc changes and security text

Done on 14 Dec 2026. The norms come from the project's own documents and PR history: qubes-doc, qubes-posts, qubesos.github.io and qubes-secpack, plus the PR and issue data in STYLE-DATA-20261214. Nothing was posted, queued or pushed.

## Files

| File | What it is |
|---|---|
| `DOCS.md` (112 lines) | How to write a qubes-doc change: where it goes, page structure, markup, commands, images, the glossary terms, what reviewers ask for (linked), and the exact CI build command. Becomes `qubes-description-quality/references/doc-style.md`. |
| `SECURITY-WRITING.md` (78 lines) | How Qubes states attacker, control, boundary, affected releases and configurations, impact and mitigation; the words it uses and avoids; how wording scales with severity; its scope rules; three QSBs as models. Becomes `references/security-writing.md`. |
| `PROPOSED-CHANGES.md` | Exact replacement text for D4, edits to D2.1, D2.2, D3.3, D3.4 and D6, a new D2.10 for doc PRs, and a new qubes-doc entry for `qubes-code-quality/references/repos.md`, each with evidence. |
| `data/` | Evidence and method notes (`data/README.md`). |

## What we found

1. **Doc CI is a single Read the Docs build that fails on any Sphinx warning.** `.readthedocs.yaml` sets `fail_on_warning: true` and `conf.py` sets `nitpicky = True`. The PR build runs `python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . <out>` (read from RTD build 36628611 of PR #1786). We ran it on `main` 43dfee9c: exit 0, no warnings. `sphinx-lint` isn't enforced; `main` has 122 findings.
2. **Doc reviewers ask for the same things again and again.** Use glossary terms ("I would prefer NOT to use VM in place of 'qube'"). Don't duplicate material; link instead. One change per commit and one topic per PR. Fix every Sphinx warning. Keep images in `attachment/doc/`. Show where to run each command. Test the instructions on a real release. Use admonitions sparingly. Don't oversell Qubes. Human doc PR descriptions are tiny: median 7.5 words, and none embed screenshots.
3. **Every QSB since 2024 (31 of 31) has the same seven sections**, ending with Affected systems, Patching, Credits and References. The Impact sentence names the attacker by role ("a malicious qube") and the victim ("into dom0", "other qubes"). Severity comes from the effect and the scope, never from adjectives: the 2020-2026 QSBs use "critical", "severe", "serious" and CVSS zero times. Certainty is graded with fixed phrases ("can attempt to exploit ... in order to", "believed", "cannot be ruled out").
4. **The project publishes its own scope rules.** DoS-only issues don't count as security (XSA tracker). In-VM issues normally don't, except Qubes code that handles untrusted input (QSB-119). Physical attacks are out of scope unless Qubes controls the mechanism (QSB-111). Community templates have no security support (#11350). Maintainers call defense in depth "extra hardening" (#11406).
5. **Our security items don't read like that.** By regex, the attacker appears in the first two sentences in 7 of 20 issues and 6 of 18 PRs. Default-vs-opt-in scope appears in 6 and 5. Code identifiers are in sentence 1 in 17 and 14. "malicious" appears 0.11 times per 1,000 words, against 1.98 in QSBs. Length isn't the gap: our issue summaries (median 134 words) are about as long as the Summary plus Impact of Qubes' own-code QSBs (median 162).
6. **QSB-128 is the security team's rewrite of our qubes-issues#11316**, and QSB-127 credits us second. Our sentence 1 named `do_shm_update()`. Their Impact says: "A malicious qube can show a window with no normal decorations and with a white border instead of a frame in its own color."

## Decision for the orchestrator

PROPOSED-CHANGES D4.2 lets shown memory corruption of another qube's input count as `sec`, provided the text says "Code execution was not shown". That follows the security team's practice ("Privilege escalation and information leaks cannot be ruled out"), but it is looser than the current "DoS-only is never sec" rule, so it needs a yes or no before the skill is updated. Everything else applies as written.

## How it was checked, and limits

- Quotes were copied from the cloned files and the PR or issue data. Counts come from scripts over the saved data, and `data/README.md` gives the filters and regexes. The regex scores are approximate.
- The anonymous GitHub API quota on the shared lane host ran out mid-run, so PR checks were read from the public Read the Docs API and the STYLE-DATA files. Review comments carry no per-comment URLs, so citations link the PR.
- 100 doc merges since 2024 show a deleted account as merger. Named mergers are unman (52) and maiska (35).
- No proof folders for publication. No duplicate risk: nothing here becomes a PR, issue, comment or mail. Doc patches are non-security, so they stay stopped under the 14 Dec decision. D2.10 and the repos.md entry apply once doc patches are allowed again.

## Next steps

Copy `DOCS.md` to `qubes-description-quality/references/doc-style.md` and `SECURITY-WRITING.md` to `references/security-writing.md`. Then apply sections 1 to 5 of `PROPOSED-CHANGES.md` once the D4.2 decision is made.

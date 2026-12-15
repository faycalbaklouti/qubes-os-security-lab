# Proposed changes to the installed skills

These changes make our security write-ups and doc patches read like the project's own. Each change gives the exact new text and its evidence. Evidence keys point to `SECURITY-WRITING.md` (SW), `DOCS.md` (DS) and the files in `data/`.

## Why D4 changes: what the data shows

| Measure (regex counts, `data/ours-sec-*-scored.json`) | Our 20 security issues | Our 18 security PRs | Qubes (QSBs) |
|---|---|---|---|
| Attacker named in the first two sentences | 7 | 6 | every Impact section names one (31 of 31 since 2024) |
| Default vs opt-in configuration stated | 6 | 5 | every QSB has an Affected systems section (31 of 31 since 2024) |
| Code identifiers in sentence 1 | 17 | 14 | 2 of 6 own-code QSBs since August by the same regex, a tool name (`qvm-copy-to-vm`) and an acronym (CTAP); no function names, which go to Technical details |
| "malicious" / "attacker" per 1,000 words | 0.11 / 0.56 | 0 / 0.31 (visible text) | 1.98 / 2.56 |
| Our "Security grounds:" label used | 1 | 2 | never; QSBs use Impact and Affected systems |
| Severity adjectives (critical, severe, serious, trivially, CVSS) | 0 | 0 | 0 in 42,951 words (2020-2026) |

The same flaw, as we wrote it and as the security team wrote it:

- Our qubes-issues#11316, sentence 1: "Undecorated `override_redirect=1` popups rely on `qubes-guid` (`gui-daemon/xside.c:do_shm_update()`) to draw a 2-pixel colored frame identifying the owning qube."
- QSB-128 Impact: "A malicious qube can show a window with no normal decorations and with a white border instead of a frame in its own color." Affected systems: "All supported Qubes OS releases are affected."

Our text starts from the code and never names the attacker. Qubes starts from the attacker and what the user sees. The proposed D4 keeps the user's standing rule (the first lines say who the attacker is and what they control, which boundary they cross, the precondition, and what was shown) but writes those slots in the project's own form.

## 1. qubes-description-quality: replace section 4 (D4) with this text

```markdown
## 4. Priority and security grounds (D4)

- **D4.1 Security grounds, in the first lines, in the project's own form.** A `sec` item states its grounds before any file, function or variable name, as three plain sentences shaped like a QSB's Impact and Affected systems sections (`references/security-writing.md`). In a PR they form paragraph 2 (D2.1). In an issue they follow sentence 1 of Brief summary. No label and no heading.
  1. Impact: `<attacker> can <effect, named by who is hurt> [if <precondition or user action>].` Name the attacker by role, as Qubes does: "a malicious qube", "a compromised net qube", "an attacker who has compromised sys-usb", "whoever crafted a backup that is restored in paranoid mode", "an attacker who controls an update mirror". Name the boundary by its victim: dom0, other qubes, the qube the user opened the file in, the colored frame that shows which qube owns a window, Qubes OS as a whole. A needed user action goes in an if-clause: "if the user copies a file from dom0 to that qube".
  2. Affected: the releases and configurations, and whether a default install is one. "All supported Qubes OS releases are affected." or "Only systems where <opt-in feature> is enabled are affected; it is off by default." Say what was not checked ("other window managers were not tested").
  3. Shown: what we demonstrated, on what, how often, and what we did not show, with the conditions, as QSB-119 reports a reporter's test ("successfully exploited in less than 3 % of attempts. Moreover, his demonstration required a very long path ...").
  If one of the three can't be filled from evidence, the item is `bug`. This is the user's rule of 14 Dec (first lines say attacker and what they control, boundary, precondition, what was shown), written the way the Qubes security team writes it. [QSB] [SW] [U14]
  Example (facts from #11351 only): "A malicious qube can cover the title bar and colored frame that dom0 draws around one of its windows, except for a 9-pixel band at the top, so it could draw a title bar naming another qube in their place. Qubes OS 4.3 with the default xfwm4 window manager is affected; other window managers were not tested. Shown on a Qubes OS 4.3.2 dom0: the covering itself in 5 of 5 tries, with `qubes-guid` started by hand; a painted fake title bar was not shown."
- **D4.2 What Qubes counts as a security issue.** Classify by the project's published rules, and when the class isn't obvious say which rule applies:
  - Denial of service only is `bug`: "we do *not* classify mere denial-of-service (DoS) attacks as affecting the *security* of Qubes OS" [XSAT]. Memory corruption of data another qube controls is different: QSBs for it say "Privilege escalation and information leaks cannot be ruled out" (QSB-115, QSB-129). We file it as `sec` only when the corruption itself is shown (a sanitizer report or equivalent), adding "Code execution was not shown." A crash alone stays `bug`.
  - Inside one qube is `bug` when the attacker already runs code there. The exception is Qubes' own code whose job is to handle untrusted input, such as a file name or a message from another qube: "Normally, we do not issue Qubes security bulletins for purely 'in-VM' vulnerabilities", except here because "qvm-open-in-vm is specifically intended to operate on untrusted input" (QSB-119).
  - Physical access is out of scope unless Qubes itself controls the mechanism. QSB-111 counted a lock-screen bypass "since Qubes OS does have control over keyboard input interception on the lock screen". Name that mechanism (USB keyboard policy, lock screen, boot media the installer trusts).
  - dom0 attacking dom0, features Qubes doesn't use or disables at build time, and hardware outside the target class are not `sec` [XSAT] [SW 5].
  - Community templates and features the docs mark as not security supported are `bug` whatever the impact: "community templates are not covered by security support, so there will be no QSB" [#11350].
  - A change that only adds a layer (the attacker needs another bug first, or already has what the change protects) is `bug`, described as hardening, the maintainers' own word ("we can disable OEMDRV as an extra hardening", [#11406]).
  - "Affected" means the security of Qubes OS is affected, not that the code runs ([XSAT]; "'affect Xen' is not exactly the same as 'relevant in our use case'", [SP87]).
  The security team address is only for demonstrated vulnerabilities ("Please do not attempt to contact the Qubes security team unless you can demonstrate" one, [QSEC]).
- **D4.3 Words that carry severity.** The effect and the scope carry the severity, never an adjective: QSBs since 2020 never use "critical", "severe", "serious", "trivially" or a CVSS score. Write "can" only for what was shown. Write "can attempt to exploit this vulnerability in order to <effect>" for a path we argue but didn't run, then "may" or "might", "believed", "unlikely", "in theory" as the evidence thins. State limits as exactly as impact ("It does not affect other window decorations", QSB-104; "does not allow for extracting or manipulating secret keys", QSB-124), and mention anything that would alert the user (QSB-127). Use the QSB and glossary nouns: qube, dom0, net qube, sys-net, sys-usb, stubdomain, interface qube, disposable. Write AppVM, DispVM or NetVM only as class names in code font. [SW 4] [DS 6]
- **D4.4 Priority comes from the skeptical judge.** Its inputs: how many users can hit it (default setup or opt-in feature), the damage (isolation break, data loss, crash, annoyance), whether a workaround exists, and what maintainers did with similar items. Maintainers labelled our two window-frame bypasses `P: major` and `security` (#11316, #11351). The security team still issues QSBs for opt-in features (CTAP proxy QSB-120, split-gpg2 QSB-124), so opt-in lowers priority but doesn't decide the kind. "does not appear to be something that hit any real user" [#363]. The title suffix and the template follow from the judge (AGENTS.md 7b).
- **D4.5 Intended design and terms.** When the documented or previously stated design covers the behaviour, it isn't a bug ("Is it really? ... I'd say currently it works as intended", [#11414]). At most, file a feature request naming the use case. Use the project's terms (`references/doc-style.md` section 6). [#11367] [#11323] [#11365] [#11414]
```

## 2. qubes-description-quality: other edits

| Where | Current text | New text | Evidence |
|---|---|---|---|
| D2.1 item 2 | "Security grounds (only for a `sec` item), right after paragraph 1 (D4.1)." | "Impact, Affected and Shown sentences (only for a `sec` item), right after paragraph 1 (D4.1)." | QSB shape [SW 1] |
| D2.2 table row | "Security grounds (sec only) \| 3 sentences, 70 words \| attacker and what they control, boundary, precondition, what was shown" | "Impact, Affected, Shown (sec only) \| 3 sentences, 70 words \| D4.1: attacker by role and the victim, releases and default-or-opt-in, what was shown and what wasn't" | QSB-118 Summary plus Impact is 70 words |
| D3.3 Title, after the `sec` sentence | "A `sec` title may run longer so that it names where the attacker comes from ("from an untrusted backup")." | Keep it, then add: "A `sec` title says what the attacker can do in user terms, with no function names, as QSB titles do ("Colored frame bypass on certain windows", "Global clipboard injection", "Partial filtering bypass in split-gpg2"). Prefix "Potential" when exploitation wasn't shown (QSB-119)." | [SW 1]; #11316 title vs QSB-128 |
| D3.3 terms | "Use Qubes terms (qube, disposable, net qube, manually set IP)." | "Use the glossary terms (`references/doc-style.md` section 6): qube, app qube, template, disposable, disposable template, net qube, service qube, interface qube, manually set IP." | [GL], DS 6 |
| D3.4 Brief summary row | "3 sentences, 60 words. Security grounds add up to 70 words (D4.1)" | "3 sentences, 60 words. A `sec` item adds the D4.1 Impact, Affected and Shown sentences, up to 70 words" | D4.1 |
| D6 row 11 | "A `sec` item has the grounds paragraph with every slot backed by evidence (and is not DoS-only / same-domain). A `bug` item makes no security claim (D4.1)" | "A `sec` item opens with the D4.1 Impact, Affected and Shown sentences, before any code name, each backed by evidence. It passes the D4.2 scope rules and uses no severity adjectives (D4.3). A `bug` item makes no security claim." | D4 |
| New D2.10 | none | the text in section 3 below | DS 9 |
| Section 7 Sources | | add the rows in section 5 below | |

## 3. qubes-description-quality: new D2.10 for documentation PRs

```markdown
- **D2.10 Documentation PRs (qubes-doc).** Merged human doc PRs since 2024 have bodies of 7.5 words median, 37 at the 90th percentile; 25 of 86 are empty. Visible text: 1-3 sentences, at most 60 words, saying what the page now says and why, where the steps were run (release and template), and `Closes QubesOS/qubes-issues#N`. The Read the Docs preview (`https://qubes-doc--<PR>.org.readthedocs.build/en/<PR>/`) replaces screenshots in the body. Folds (U14): the clean Sphinx build output and the commands run when testing the instructions. The page itself follows `references/doc-style.md`. One topic per PR, one change per commit, imperative subjects (median 43, p90 64 characters). A doc change that depends on code waits until that code is merged. Send the PR rather than a doc issue: reporters "will likely be asked to submit a pull request". [DS] [ED]
```

## 4. qubes-code-quality `references/repos.md`: add qubes-doc

The current file has no qubes-doc entry. Add this row to the Summary table:

```markdown
| qubes-doc | Read the Docs PR build: `python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . _build/html` (any warning fails) | `sphinx-lint` as a local aid only | no hard wrap in prose; 3-space indent | n/a | 43 / 64; plain imperative sentences ("Add", "Update", "Remove", "Fix"), 11 of 117 prefixed |
```

And this section under "Details and maintainer notes":

```markdown
### qubes-doc (documentation, reStructuredText)
- CI: each push to a PR starts a Read the Docs build with `fail_on_warning: true` (`.readthedocs.yaml`) and `nitpicky = True` (`conf.py`), so any Sphinx warning, broken cross-reference included, fails the check. Locally: `python -m pip install -r requirements.txt`, then the command in the table. It passed on `main` 43dfee9c with Sphinx 8.1.3 and no warnings. `sphinx-lint` reports 122 findings on `main` itself, so run it on changed files only. Preview: `https://qubes-doc--<PR>.org.readthedocs.build/en/<PR>/`.
- Branches: `main` (development), `r4.3` (current), `r4.2` (EOL; PRs closed). Open the PR against one branch.
- Writing rules: `qubes-description-quality/references/doc-style.md` (style guide, glossary terms, markup, commands, images, what reviewers ask).
- Reviewers since 2023: maiska (170 comments) and parulin (130) review most, then unman (66), ben-grande (44), andrewdavidwong and rapenne-s (19 each), and marmarek (17). unman and maiska are the named mergers since 2024, and they fix small things themselves when merging (#1764). Reviewers run the instructions on a real release (#1302, #1631).
- Images: only in `attachment/doc/` of this repository ("qubes-attachment is not used for doc anymore", #1756).
```

## 5. New Sources rows for qubes-description-quality

| Key | Source |
|---|---|
| QSB | https://github.com/QubesOS/qubes-secpack/tree/main/QSBs (QSB-104 to 129 cited by number) |
| XSAT | https://www.qubes-os.org/security/xsa/ |
| SP87, SP66 | https://github.com/QubesOS/qubes-secpack/pull/87, /66 |
| SW, DS | `references/security-writing.md`, `references/doc-style.md` (this lane's SECURITY-WRITING.md and DOCS.md, copied verbatim) |
| ED, GL | https://doc.qubes-os.org/en/latest/developer/general/how-to-edit-the-rst-documentation.html, https://doc.qubes-os.org/en/latest/user/reference/glossary.html |
| #11316, #11350, #11351, #11406, #11414 | https://github.com/QubesOS/qubes-issues/issues/N |

## 6. What these changes don't do

- They don't relax the claim bar. D4.2 lets memory corruption count as `sec` only when the corruption is shown, and the text says what wasn't shown. The orchestrator should confirm this one rule: it follows the security team's practice ("cannot be ruled out") more closely than our current "DoS-only is never sec".
- They don't change AGENTS.md. Its title-suffix rule asks for the same four facts, and D4.1 supplies them.
- Doc PRs are non-security and stay stopped under the 14 Dec decision. D2.10 and the repos.md entry apply once doc patches are allowed again; until then they also shape tracker notes about doc problems.

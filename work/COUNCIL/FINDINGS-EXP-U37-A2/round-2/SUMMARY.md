# Council FINDINGS-EXP-U37-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 22 cuts applied, 0 not found | - | - | 56 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U37-A2/round-2/cut-docs-prose.patch` (22 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "SecureDrop Workstation is the Freedom of the Press Foundation's project for Qubes OS." WITH "Freedom of the Press Foundation develops SecureDrop Workstation for Qubes OS."
- REPLACE "This isn't a Qubes Security Bulletin. The rating is this tracker's." WITH "This tracker assigns the rating. This isn't a Qubes Security Bulletin."
- REPLACE "The audit covered the head of the main branch of SecureDrop Workstation on 14 December 2026, commit [`b7f8edbd55`][sw]." WITH "The audit covered SecureDrop Workstation `main` at [`b7f8edbd55`][sw] on 14 December 2026."
- REPLACE "No configuration change was tested as a workaround." WITH "No configuration workaround was tested."
- REPLACE "No upstream issue or pull request was about this." WITH "No upstream issue or pull request covered this."
- REPLACE "The audit checked SecureDrop Workstation from inside its qubes on Qubes OS 4.3." WITH "The audit ran on Qubes OS 4.3."
- DELETE "The USB finding is a security issue."
- DELETE "The `@dispvm` finding is narrower than first reported."
- REPLACE "The updater can also hang, not only crash" WITH "The updater can hang or crash"
- REPLACE "The first run missed the existing upstream source-key issue." WITH "The first run missed the upstream source-key issue."
- REPLACE "The verifier's logs for findings 01 to 03 were lost before publication. For those findings these pages use the logs of the first run and the notes of the verifier." WITH "The verifier's logs for findings 01 to 03 were lost before publication. These findings rely on the first run's logs and the verifier's notes."
- DELETE "Alone this matters little."
- REPLACE "The other non-security findings, and the side finding in Qubes, came from code reading and test runs rather than from user reports, so they stay in this tracker." WITH "The other non-security findings, including the Qubes finding, stay here because they came from code review and tests rather than user reports."
- REPLACE "These logs back five findings without security impact and the clean results of one audit run." WITH "These logs cover five non-security findings and one audit run's clean results."
- REPLACE "A source that a sync deleted could come back with a new key." WITH "A source deleted during sync could return with a new key."
- REPLACE "The security finding of the same audit, a USB device with a keyboard function, has its [own proof page][usb]." WITH "The audit's USB security finding has its [own proof page][usb]."
- REPLACE "The arm with the test change undone didn't run here." WITH "This run omitted the rollback test."
- REPLACE "That log was lost before publication, and the result comes from the verifier's notes." WITH "That log was lost before publication. The verifier's notes are the source."
- REPLACE "The first run called the updater's functions in dom0 on the installed module, not through its window." WITH "The first run called the installed updater's functions in dom0 without opening its window."
- REPLACE "The logs retain the original output except for these changes:" WITH "The only changes to the logs were:"
- REPLACE "The [advisory][adv] has the impact, a check for your own system and the fix state." WITH "The [advisory][adv] covers impact, self-checks and fix status."
- REPLACE "The logs are unchanged from the runs." WITH "The logs are unedited."

### Reader

1. This documents a SecureDrop Workstation audit that found one security issue, five other bugs and a related Qubes configuration problem. The main finding concerns the qube that handles journalists' USB exports. The audit distinguishes what was demonstrated in the lab from what was confirmed on a full installation.

2. Journalists using SecureDrop Workstation could lose control of the qube that handles their exports when an untrusted USB device is attached. The lab demonstrated root access in that qube. Access to exported files or passphrases wasn't demonstrated.

3. It adds an advisory, audit notes and two proof pages. It documents a possible mitigation and its test results. It doesn't change SecureDrop itself.

4. The separate advisory gives affected users a place to check their exposure and understand the limitations. The audit notes explain why the other findings received lower ratings, and the proof pages preserve the evidence behind those decisions.

5. I'd ask whether the advisory's opening claim and “Am I affected?” conclusion are justified by the distinction between the lab and full-install results. I'd also ask whether SecureDrop has received the private report its policy requests. The audit notes say that what root can reach wasn't covered, while the advisory describes some policy checks. I'd want that distinction clarified.

6. I would have skimmed these sentences:

   > That qube is `sd-devices`.

   > Freedom of the Press Foundation develops SecureDrop Workstation for Qubes OS.

   > A verifier checked every finding, partly in its own lab.

   > Its results take precedence here.

   > The first run missed the upstream source-key issue.

   > The side finding cites the `qubes-core-agent-linux` commit above.

   > Both commits were the heads of `main` on 14 December 2026.

   > No result here depends on timing or memory.

   > Names containing `u37` or `U37` retain the audit's internal name.

7. Yes, but there's no collapsed “Testing and verification” section in the supplied text. I'd open the linked proof page and the full-install repeat to understand exactly which conclusions each run supports.

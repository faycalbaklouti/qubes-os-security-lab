# FINDINGS-EXP-U58, council round 1: responses

Author: anthropic/claude-opus-5-5 (this session ran on the route ai-gateway-anthropic/claude-opus-5-5 from about 09:50 UTC, after a retry; same model). Critic for the cut pass and the reader: openai/gpt-6.3-astra. Result: clean, 0 open reader points.

The round judged the cut text. I took the cut text where it keeps every fact, fixed the four points the reader raised in answer 5, and rejected the cuts below that drop a required fact or break a writing rule. Because the delivered text now differs from this round's input, round 2 runs on the exact text that ships.

## Cuts (39 applied by the script)

| # | Cut | Outcome |
|---|---|---|
| 1 | audit lead: "The audit tested SecureDrop Workstation ... with hostile server data, submissions and emulated USB drives." | accepted |
| 2 | audit lead: known gaps sentence | accepted in substance, merged into one sentence with "The other findings are minor", which the reader skimmed on its own |
| 3 | audit lead: "The repeats below cover earlier findings ..." | rejected in part: kept "of an earlier audit" and added "Those findings and their security assessment belong to the earlier audit". Reason: the reader asked (answer 5) that the security conclusion clearly cover only the new findings; the cut removed that scope |
| 4 | "None of the new findings has an advisory page." | accepted as a deletion of the whole sentence: the reader skimmed it, and the next heading gives the reason |
| 5 | second-review sentence | accepted in a shorter form, "A second review read the code and the logs of the live run ... These pages follow it where the two disagree". The brief requires the page to say that the verifier's verdict wins; "the two" now has an antecedent |
| 6 | sync test level | accepted |
| 7 | 1 ms timeout | accepted |
| 8 | final policy check | accepted in substance; the bullet keeps its label "The final policy check." for parallel bullets (S7) |
| 9 | reports sentence | accepted, present tense ("are published here only and were not sent") |
| 10 | export lead: test change | accepted, with "parsing pattern" so the noun has an antecedent |
| 11 | "It affects journalists ..." | accepted |
| 12 | "The copy in `sd-devices` disappears ..." | accepted |
| 13 | "The tool runs in `/home/user`." | accepted |
| 14 | disk check sentence | accepted and extended for reader point 5.1: it names the one folder on the drive image and the export log line of the run that wrote it |
| 15 | "The change was for testing only." | accepted |
| 16 | second review with pexpect | accepted, with "A second review" because the sentence that defined the term is gone |
| 17 | delete "The audit had two parts ..." | accepted on all three proof pages that had it; the reader skimmed the remaining copies too |
| 18 | sync lead | accepted, with "its main branch" in words: a code name in the first sentence trips the lead rule (D2.1) |
| 19 | "It accepted an unencrypted message and file. A negative size ..." | accepted |
| 20 | "GnuPG's error output only when nonempty" | rejected: a possessive on a program name breaks W12. Kept "the error output of GnuPG only when it isn't empty" |
| 21 | "A fix must accept only non-negative integer sizes ..." | accepted; the other two "What a fix has to do" lines on that page follow the same form |
| 22 | "The gzip reader checks only the first 1024 bytes" | accepted as "The gzip header reader reads only the first 1024 bytes": the code reads them, it doesn't check them |
| 23 | file name fix | accepted |
| 24 | delete "This check repeats one of an earlier audit." (sync page) | accepted; the heading says it is a repeat, and the audit notes list it as one |
| 25 | "Only the new key could decrypt the next reply" | accepted |
| 26 | live checks lead: admin qubes | accepted, with "the grsec kernel" for "grsec" |
| 27 | delete "Two checks of an earlier audit were repeated." | rejected: it scopes the next sentences as another audit's findings, which reader point 5.4 asked for |
| 28 | delete the sentence about the two commit links | accepted |
| 29 | preload sentence | accepted |
| 30 | delete the screenshot sentence | accepted; the image alt text says the same |
| 31 | "The test qube `non-sd-qube` called `@dispvm`." | accepted; the section heading carries "outside SecureDrop" and "asks dom0 for a disposable" |
| 32 | USB repeat intro | accepted |
| 33 | delete "This page records only what the repeat showed." | accepted; the sentence before it keeps the scope |
| 34 | log names `finding-01` and `finding-04` | accepted |
| 35 | delete the viewer page's first sentence | rejected: it is the plain-words lead, and the replacement would open the page with code names (D2.1, T1) |
| 36 | viewer: two disposables reported the handler | accepted, with the type name kept, because "How to check it" uses it |
| 37 | "The 37-line `mimeapps.list.sd-viewer` omits that type ..." | accepted |
| 38 | delete "So it shows only that the other file's content was absent." | accepted; the sentence before it states the limit |
| 39 | delete "The versions tested give `send-to-usb.desktop`." | accepted; the console block shows the output |

## Reader, answer 5

1. "Does the disk log distinguish all three export runs?" Fixed: the export page now says that the only export folder on the drive image after the three runs was `sd-export-20261215-060920`, and that the export log line 310 shows the run with the test change writing that folder.
2. "Why does the audit summary say all remaining admin calls are services every qube may call ... `qubes.ClipboardPaste` with exit code 127?" Fixed: the audit notes now say that of the 19 calls that weren't refused, 18 are default services and one is a clipboard call that the SecureDrop admin policy allows. The live checks page cites line 9 of `31-securedrop-admin.policy` at `b7f8edbd`. Its SHA-256 equals that of the installed file in the versions log.
3. "Why does the summary say an outside qube got a disposable when the detailed proof establishes only a policy decision and a client timeout?" Fixed: the audit notes and the lead of the live checks page now say that policy allowed the call to a new `sd-viewer` disposable. The audit notes also say "SecureDrop's own calls stayed allowed" instead of "still worked", because those calls also ended in client timeouts.
4. "Check that the conclusion about security impact applies to the new findings only." Fixed: the audit lead says "None of its own findings is a security issue" and "Those findings and their security assessment belong to the earlier audit".

## Reader, answer 6 (skimmed sentences)

- "The other findings are minor." and the known-gaps sentence: merged into one sentence (cut 2).
- "None of the new findings has an advisory page.": deleted (cut 4).
- The two second-review sentences: kept in a shorter form. The brief requires the page to say that the verifier's verdict wins.
- "These corrections come from the raw logs.": deleted; the heading now reads "Where the raw logs correct both notes".
- "The live run's reports cite older line numbers." and "These pages use the lines at `72630be6`.": deleted. The live run's reports aren't published, so readers can't compare the numbers.
- "The audit had two parts ...": deleted on every page (cut 17).
- "KSM was on at the KVM host and off in dom0." and "No result here depends on timing or memory.": kept. The workspace rules require every proof to state whether KSM was on where the test ran.
- The model line and "Written with AI assistance.": kept, as the disclosure rules require.

## Reader, answer 7

These are tracker pages, not a PR body, so they have no "Testing and verification" fold. No change.

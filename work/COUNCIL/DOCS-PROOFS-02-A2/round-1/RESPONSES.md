# Round 1 responses (DOCS-PROOFS-02-A2, prose, author Claude Opus 5.5)

Critic: GPT 6.3 Astra (cut pass, 38 edits, and reader). Result: clean, the reader restated the lead. The answers below say what the real pages now carry. Diff before round 1: 26 files, 1597 insertions, 643 deletions.

## Cuts

| # | Page | Cut | Answer |
|---|---|---|---|
| 1 | split-gpg2 43 | "The stock server ran a build of `main`, ..." | Accepted, worded "The stock server ran `main`, and the other ran the PR." |
| 2 | split-gpg trusted-key | lead's first two sentences into one with `--trusted-key <fpr>` | Rejected. The first sentence of a page states the problem without code names (description skill, lead check); the merged sentence would open with a code name. |
| 3 | split-ssh agent-filter | "The logs don't record the KSM state ..." | Accepted, worded "The logs don't record dom0's KSM state for these times." The checker requires a timing word in a sentence that names KSM. |
| 4 | split-ssh option files | delete "The Results section below shows it ..." | Rejected. It is the "what was shown" ground of the security-grounds paragraph, which the cut rules say never to cut. |
| 5 | split-ssh option files | "The issue's six-line reproducer ran exactly as written ..." | Accepted. |
| 6 | usb-proxy 65-rerun-l4 | delete "The USB stick is virtual." | Accepted; the lead says so. |
| 7 | usb-proxy 65-rerun-l4 | two sentences on the PR run's starting state into one | Accepted. |
| 8 | usb-proxy 65 | naming sentences into one | Accepted, worded "... and their names begin with `e2e-` in the logs." (the names begin with it, not the qubes). |
| 9 | malformed-interfaces | "Both logs have two `Traceback` lines ..." | Accepted. |
| 10 | usb-import port lock | delete "They sit on the ports ..." | Accepted; the Result section gives the ports. |
| 11 | yubikey | delete "The command line gives the same picture." | Accepted. |
| 12 | yubikey | delete "dom0 was restored afterwards." | Accepted, with "afterwards" moved into the next sentence. |
| 13 | builder-archlinux 83 | the two date sentences into one | Accepted, worded "The 16 Dec 2026 runs on this page replace the 12 Dec record of an earlier, larger version of the change." to keep the scope of the date. |
| 14 | builder-archlinux 83 | "The test system gives templates no network. So ..." | Accepted. |
| 15 | builder-gentoo 15 | two Not-covered sentences into one | Rejected. The merged sentence carries three code names, which the identifier-density check (W11) flags. |
| 16 | builder-rpm 161 | delete "Each step ran in Fedora 44 against the live `dl.google.com`." | Accepted; the lead and "What was tested" give it. |
| 17 | builderv2 272 | the revision sentences into one | Accepted. |
| 18 | builderv2 272 | "The regression run signed, signed again ..." | Accepted. |
| 19 | builderv2 273 | drop "multi-gigabyte" | Accepted. |
| 20 | builderv2 copy-out | drop "real" from the regression run | Rejected. "Real" marks the evidence tier (a real disposable, real qrexec, the real unpacker), as opposed to the stubbed signing on the sibling publish page. |
| 21 | builderv2 host-git | lead into "Only the manual developer command `qb package diff` ..." | Partly accepted. The first sentence keeps no code name (lead check) and is shorter: "only a manual developer command ran helpers from a fetched git config". |
| 22 | builderv2 publish-state | delete the lead's first sentence | Rejected. It is the plain statement of what the five bugs do, and without it a code name would open the page. |
| 23 | whonix 32 | the two setup sentences into one | Accepted. |
| 24 | 10313 | delete "The nested HVM boot was skipped." | Accepted; the bullet already says the boot was not covered. |
| 25 | 10960 | lead into one sentence with `lightdm.service` | Rejected, for the same lead rule as 2. |
| 26 | 10960 | delete "A clean shutdown still cleans up." | Rejected. Each regression bullet opens with the behaviour it checks, so the reader can scan the list; the first bullet does the same. |
| 27 | 540 | delete "The template boots and runs commands." | Accepted. |
| 28 | 540 | "That is unrelated to the PR, and it is the same in both arms." | Accepted. |
| 29 | 540, 543 | delete "The evidence tier is a live run on bare metal." | Accepted on both pages; their leads and Environment sections say physical hardware. The 541 sentence stays, because it adds "with the whole `main` stack". |
| 30 | 541 | delete "The test machine is shared, so the before window is not clean." | Accepted; the next sentence now names "the shared machine" and "the before window", so no pronoun is left without its noun. |
| 31 | 542 | the CI-environment sentences into "Only tests changed ..." | Accepted as a deletion: the reader would skip the replacement too (answer 6), and the lead already says the record is the upstream CI because only test code changes. |
| 32 | 542 | the pipeline sentences | Accepted, as two short sentences instead of labelled fragments. |
| 33 | 543 | delete "The host state was restored afterwards." | Accepted, with "Afterwards" moved into the next sentence. |
| 34 | 544 | the column sentence | Accepted. |
| 35 | 544 | delete "Only the audiovm service is enabled there." | Accepted; the lead says "with the service `audiovm` only". |
| 36 | 544 | delete "The root of an AppVM doesn't persist." | Partly accepted: the sentence goes, and the fact moves into the install sentence ("the AudioVM's non-persistent root"), because it is a property of this test, not only of Qubes. |
| 37 | 544 | delete "The code hunk applied unchanged." | Accepted; "its code diff is identical to the PR" covers it. |
| 38 | 545 truncated | "The errors and pylint messages are identical on `main`, so ..." | Accepted, worded "The errors and pylint messages come from the container, not from the change." |

## Reader

- Answer 5, yubikey: the lead said dom0 "granted the login". Fixed: it now says the YubiKey check let a login through, and that the test drove the check through a dedicated PAM service with stand-ins for the token in a qube.
- Answer 5, #544: "Audio worked with both builds" said more than the logs show. Fixed: "With both builds, the audio qube started the audio process for the HVM, and it connected to its sink."
- Answer 5, "we send only security fixes upstream for now": fixed on the four unsent pages (usb-import port lock, publish-state, 10313, 10960) to the dated form "Since 14 December 2026 the audit sends only security fixes upstream, so this one stays in this tracker."
- Answer 6: the sentences listed repeat across pages because each page stands alone; they stay on their own page, except the #542 CI sentence (cut 31).
- Answer 7: the pages are the test records themselves, so they carry no "Testing and verification" fold. The checks of the documentation change (guard, links, rendering, tables) are in the lane's SUMMARY.md.

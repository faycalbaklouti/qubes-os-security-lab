# Page 33, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted: DELETE "The page also covers smaller bugs in the PDF converter, the image converter and Video Companion.".
1. Accepted: REPLACE "A compromised client qube that policy lets use the agent can get signatures from the keys in the vault without the limits the user set. T...".
2. Accepted: REPLACE "The page is in this folder because split-ssh is opt-in and not installed by default.".
3. Accepted: REPLACE "The open agent protocol lets one client deny authentication to the others or inject a key, and it was shown with real OpenSSH in a harnes...".
4. Accepted: REPLACE "The converter bugs are defence in depth and correctness: a compromised PDF disposable already holds the PDF's password and plaintext.".
5. Accepted: REPLACE "The Video Companion bugs let a broken or compromised webcam qube make dom0's webcam list fail, a denial of service only.".
6. Rejected: REPLACE "Tag of this audit". Every page of this folder labels the row "Tag of this audit".
7. Accepted: REPLACE "OpenSSH 9.9 and later check PKCS#11 symbols before keeping a `dlopen` handle, so running an arbitrary non-PKCS#11 library is **not** clai...".
8. Accepted: REPLACE "The message filter alone already blocks smartcard requests from client qubes, so users who load hardware PKCS#11 keys inside the vault sh...".
9. Accepted: REPLACE "Instead of failing, the script loads the key without its options, at every service start, including vault boot when the service starts au...".
10. Accepted: REPLACE "After DemiMarie asked on 14 December 2026 to treat an unreadable option file as an error, the revision of 16 December stops the script be...".
11. Accepted: REPLACE "A hostile review confirmed that a compromised PDF disposable already holds the PDF's password and plaintext.".
12. Accepted: REPLACE "Three more bugs were found and posted on 12 December 2026 after end-to-end runs with the shipped and patched packages:".
13. Rejected: REPLACE "This was reproduced live, and only the title field was tested.". The cut joins two sentences with a semicolon and leaves a fragment (S6).
14. Accepted: REPLACE "The dom0 extension of the opt-in `qubes-video-companion` raises exceptions on malformed webcam entries in QubesDB, and its auto-attach fa...".
15. Accepted: REPLACE "Files, functions and exact mechanisms of each finding".
16. Accepted: REPLACE "A draft cumulative raw-RGB cap was dropped after a hostile review showed that it aborted legitimate A4 PDFs of more than 411 pages.".
17. Accepted: REPLACE "A third finding, `IMG-03`, was refuted, because upstream `test_21` intentionally tests `png:path` output specifiers from trusted callers.".
18. Accepted: REPLACE "For split-ssh, until it is patched, use `ask`, not `allow`, for `qubes.SshAgent` in `/etc/qubes/policy.d/`.".
19. Accepted: REPLACE "Give untrusted client security domains their own SSH vault qubes, so that one client can't lock or clear keys that another needs.".
20. Accepted: REPLACE "A `./` doesn't help for names that contain `:`, because the converter splits on the first colon anywhere in the name. Rename such a file ...".
21. Accepted: REPLACE "All 5 patch series passed deterministic suites that fail before the fix and pass after it, a first hostile patch review and a rebuild che...".
22. Accepted: DELETE "The split-ssh filter was tested with real OpenSSH in a harness, not on a live Qubes system.".
23. Accepted: REPLACE "A separate check asked whether untrusted input from another qube could take over the instruction pointer (`RIP`) of these programs, or re...".
24. Accepted: REPLACE "What the check covered, the proof files and the command to re-run it".
25. Accepted: REPLACE "To re-run it from a clone of this repository:".
26. Accepted: REPLACE "On 12 December 2026 the page got the status of the newer findings, which were posted after end-to-end runs.".
27. Accepted: REPLACE "On 18 December 2026 the image converter workaround was corrected. It said to prefix `./` for names that contain `:`, but the converter sp...".
28. Accepted: REPLACE "On 18 December 2026 the Video Companion item was corrected. It said that the live impact on `qubesd` was not tested. The run of 16 Decemb...".
29. Accepted: REPLACE "Finding IDs and the hostile reviews (links)".

## Reader

The reader restated the lead. Answer 5: the image converter was missing from the upstream table; it now has a row (not sent, no submission recorded). The linked split-ssh patch is the older one that was not sent, as the upstream table says. Whether the revised option-file fix was shown live for all three limits, whether an `ask` rule prompts per signature or per connection, and which packages users can install today are not in the records; they are follow-ups in SUMMARY.md, and the page makes no claim about them.

## Other changes after this round

The image converter row under answer 5. Round 2 reviews the result.

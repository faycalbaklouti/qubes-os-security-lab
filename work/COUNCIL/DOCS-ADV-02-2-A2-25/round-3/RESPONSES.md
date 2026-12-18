# Page 25, round 3 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "The dom0 tool that installs templates checks each package against the key of whatever repository the update qube names, including reposit...". Sentence 1 names no code (D2.1).
1. Accepted: REPLACE "The `qvm-template` check still requires a valid Qubes signature on every package, and Qubes OS trusts those keys by default, so the bug o...".
2. Accepted: REPLACE "The Whonix template item needs a dom0 administrator to switch an existing qube to a Whonix template.".
3. Rejected: DELETE "These bugs are worth fixing because several silently override user choices.". The brief asks each page to say why the findings are still worth fixing.
4. Accepted with a change: REPLACE "Sent for the qrexec, Whonix firewall, Salt and Xfce items. The rest were not sent, see [Upstream](#upstream).", applied as "Sent for the qrexec, Whonix firewall, Salt and Xfce items. The stubdomain item was part of a bundled issue that this audit closed. The rest were not sent, see [Upstream](#upstream).". The reader's answer 5 showed that "only these items were sent" ignores the stubdomain item, which was in a bundled issue that this audit closed. The row now says so; this restores a fact rather than adding one.
5. Accepted: REPLACE "`qvm-template` reads the keys of **all** these repositories. It ignores `enabled = 0` and the options `--disablerepo`, `--enablerepo` and...".
6. Accepted: REPLACE "An independent review downgraded this to LOW, as defence in depth.".
7. Accepted: REPLACE "It rejects disabled or unknown repositories without falling back to `args.keyring` for unknown ones.".
8. Accepted: REPLACE "The same service maps the fields `permissions` and `permissions_rpid` to the CBOR keys `7` and `8`, instead of the CTAP 2.1 keys `9` and ...".
9. Accepted: REPLACE "Qubes 4.3 denies `ctap.ClientPin` by default, so an administrator must explicitly allow it.".
10. Accepted: REPLACE "Its tests and logs are in the [patch index](../../patches/verified/core-python/README.md). It supersedes the earlier".
11. Accepted: REPLACE "The storage qube sends a duplicate `<chunk>.enc` while an earlier large chunk is still being imported.".
12. Accepted: REPLACE "The extractor processes queued entries before the error marker at the tail.".
13. Accepted: REPLACE "The narrow race was not exploited live, and the final restore outcome is unknown.".
14. Accepted: REPLACE "The duplicate arrives while `ExtractWorker3` is still importing the earlier chunk.".
15. Accepted: REPLACE "When `scrypt` authentication fails, `restore.py:1251` runs `os.unlink(fulloutput)`, which deletes the previously verified chunk already s...".
16. Accepted: REPLACE "It needs a deliberate template switch by a dom0 administrator.".
17. Accepted: REPLACE "So that re-templated qube can start a clearnet disposable without a prompt.".
18. Accepted: REPLACE "So IPv6 packets that aren't TCP skip the reject rule and hit `counter accept` at line `424`.".
19. Accepted: REPLACE "A qrexec call whose service name and argument exceed about 4 KiB is refused, and the qrexec-daemon of the calling qube exits in dom0.".
20. Accepted: REPLACE "The message layouts rule out one qube disabling another's qrexec this way, but this was not tested.".
21. Accepted: REPLACE "After the reconnect, a stale handler can match a reused `SOCKET<fd>` ident. This was reproduced on `libvchan-socket`.".
22. Accepted: REPLACE "Only dom0's `/var/log/qubes/qrexec.<vm>.log` receives the data. No qube sees it.".
23. Accepted: REPLACE "A policy handler killed by a signal leaks its pending slot, because the daemon reaps only children that exited normally.".
24. Accepted: REPLACE "This availability and hardening issue affects only local users in the same qube.".
25. Accepted: REPLACE "Of 4008 property injections, 0 got through.".
26. Accepted: REPLACE "This affects only Salt states that a dom0 administrator runs, and the shipped Qubes formulas write it as `pci_strictreset`.".
27. Accepted: REPLACE "In dom0, Ctrl+Alt+L opens the logout dialog instead of locking the screen.".
28. Accepted: REPLACE "The proof index files this result as Class A1 / Class A2.".
29. Accepted: REPLACE "To re-run it from a clone of this repository:".
30. Accepted: REPLACE "On 18 December 2026 the qrexec item was corrected.".
31. Accepted with a change: REPLACE "The findings come from the third review pass, which ran 12 parallel reviews and first identified the PIN-command and denied-PIN items.", applied as "The findings come from the third pass, which ran 12 parallel reviews and first identified both PIN issues.". Restores that all findings on the page come from the third pass.
32. Accepted: REPLACE "The five searches `h01`, `h04`, `h06`, `h09` and `h11` found `0` vulnerabilities at the QSB bar after source audits and fuzzing or harnes...".

## Reader

The reader restated the lead. Answer 5: whether the template patch preserves legitimate repository overrides and how the U2F patch treats `SET_PIN` and `CHANGE_PIN` are questions about the patches that the records don't answer; they are recorded as follow-ups in SUMMARY.md, and the page makes no claim either way. The page already says the template finding was verified with mocked tests only. The upstream row was corrected as described under cut 4.

Answer 6: the quoted sentences carry ratings, verdicts, a dated correction and the model line; they stay.

This was the last round (council cap 3); the page is the round-3 cut text with the rejected cuts above restored.

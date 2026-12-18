# Page 28, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "The Linux 6.18 kernel drivers behind the Xen device files have eight memory-corruption bugs: use-after-free, double free and out-of-bound...". The lead must state what breaks on its own, not lean on the title.
1. Accepted: REPLACE "A process that may open those device files can trigger them inside its own domain, dom0 or a qube.".
2. Rejected: REPLACE "These bugs are not security vulnerabilities under the Qubes threat model, because every trigger needs local access to `/dev/xen/*` as a m...". "Not security vulnerabilities under the Qubes threat model" is the plain verdict the brief asks for.
3. Accepted: REPLACE "In default Qubes OS that group already has passwordless root, in dom0 and in default Fedora app qubes:".
4. Rejected: REPLACE "They are still worth fixing in upstream Linux: they corrupt kernel memory.". Keeps the explicit "still worth fixing" statement that every page of the folder makes.
5. Accepted: DELETE "Still worth fixing upstream.".
6. Accepted: DELETE "The fold below the list gives the files, lines and mechanisms.".
7. Accepted: REPLACE "The allocation path and the close path of `gntalloc` walk two different lists.".
8. Accepted: DELETE "The hostile verifier checked every step across Linux 6.18 and Xen 4.19.".
9. Accepted: REPLACE "It needs a PV dom0 and stays local.".
10. Accepted: REPLACE "This code is built into the dom0 kernel image, not a module.".
11. Accepted: REPLACE "The hostile verifier corrected that `kdata.num` is a 64-bit `__u64`, not 32-bit.".
12. Accepted: REPLACE "Make sure no untrusted account belongs to group `qubes` in dom0 or `sys-gui*`, and don't run untrusted processes as a member of `qubes`.".
13. Accepted: REPLACE "Each builds with Kbuild `-Werror`, fails before and passes after in a real-source ASan/UBSan test (`PRE FAIL -> POST PASS`), and passed a...".
14. Accepted: REPLACE "The patched kernel booted as a PV dom0 kernel, `6.18.65-patched`, and the `/dev/xen/gntdev` `mremap` fix was checked live".
15. Accepted: REPLACE "The bugs were found and checked by a line-by-line hostile verification (`v-w2-linux`), live `6.18.64` `objdump` disassembly of `xen-gntal...".
16. Accepted: REPLACE "The state of each patch on 17 December 2026, from the".
17. Accepted: REPLACE "A separate check asked whether these bugs, and the `qrexec-daemon` bug reviewed with them, could give an attacker control of an instructi...".
18. Accepted: DELETE "It found `0` dynamic indirect calls in `qrexec-daemon` and in the four driver modules.".
19. Accepted: REPLACE "The proof index files `qrexec-daemon` as Class A1, with `0` dynamic indirect calls across the whole 4,919-instruction `.text`. It files `...".
20. Accepted: DELETE "`PC_CONTROLLED = 0` before and after the fixes.".
21. Accepted: REPLACE "What the check found, the proof files and the command to re-run it".
22. Accepted: REPLACE "On 12 December 2026 the file name changed from `28-HIGH-LOCAL` to `28-LOW-LOCAL`, to match the evidence.".
23. Accepted: REPLACE "On 18 December 2026 the upstream note was corrected again. It read as if `qubes-core-qrexec#256` fixed the bugs on this page.".
24. Accepted: REPLACE "The ledger with the finding IDs, and the review (links)".
25. Accepted: REPLACE "The finding IDs of the eight bugs are in the [master ledger of the fourth pass]".

## Reader

The reader restated the lead. Answer 5 raised three points, all fixed: (1) the upstream status page says "Qubes OS not affected" for both privcmd reports; the page quotes that and now adds that bug 7 is in the Qubes kernel but only local `qubes`-group access reaches it. (2) "Confirmed live with objdump" now says what it shows: the vulnerable code is present in the live kernel, the failures were reproduced in sanitizer harnesses, and only the gntdev `mremap` fix was checked on a running kernel. (3) The correction of 18 December now says two of the four kernel fixes went upstream and two were not sent, matching the table.

Answer 6 is not repeated here; the quoted sentences hold facts the page keeps.

One accepted cut (25) broke the ledger link by separating its text from its target; the link was repaired to its original target.

## Other changes after this round

The three clarifications under answer 5. Round 2 reviews the result.

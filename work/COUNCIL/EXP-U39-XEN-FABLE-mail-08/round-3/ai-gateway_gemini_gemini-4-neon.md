BLOCKING: none

NON-BLOCKING:
- Public route to xen-devel with security@xenproject.org in Cc diverges from Xen's AGENTS.md rule 1 and section 5 (which require reporting possible security issues privately to security@xenproject.org alone, though a description has already been public since 5 December 2026) | owner decision; leave for the mail judge to confirm against the recorded policy conflict before sending.
- AI-only authorship and sending with no human review diverges from Xen's AGENTS.md rule 2 (human reviews and sends) | owner decision; leave for the mail judge.
- Subject suffix `[sec:mid]` is not a Xen mailing-list convention (`xen.md` section 5, `docs/process/sending-patches.pandoc`) | owner decision; leave for the mail judge.
- Line 63 (`"The cause is at staging commit 217b999d4264."`) reads ambiguously as if that commit introduced the bug, whereas paragraph 11 identifies `a35137373aa9` as the introducing commit (T2 clarity) | rephrase the opening sentence of that paragraph in words to clarify that the commit hash is the reference tree for the cited paths and line numbers rather than where the bug was introduced.
- Line 99 (`"both functions are the same there"`) violates D0 W7 (distant referent): `msixtbl_addr_to_desc()` was last named two paragraphs earlier while `del_msixtbl_entry()`, `msi_free_irq()`, and `msixtbl_write()` intervened, making the referent ambiguous | name the two checked functions explicitly instead of relying on a distant back-reference.
- Lines 37-38 (`"It saw the crash 15, 143 and 675 seconds after the start"`) and lines 86-87 (`"seen after 38 seconds"`) report the harness's `wall_sec` values, which in `scripts/run08.sh`, `earlier-runs/scripts/run_01.sh`, and `earlier-runs/scripts/run_04.sh` include a 5-second sleep after detection measured from a timestamp taken after a 3-second launch delay (the proof README qualifies these as approximate) | qualify those times as approximate or state that they are the harness's logged wall times so they match the scripts and README.
- Line 19 (`"since 5 December"`) omits the year (`2026`, stated in the proof README), which becomes ambiguous in mailing-list archives | include the year after the date.
- Line 89 (`"that build lacked the msixtbl_write() check"`) mentions only the assertion replacement at `vmsi.c:479`, whereas the previous paragraph also notes the double read of `msi_desc->irq` at `vmsi.c:467` and `470`, which commit `dbf1543401` also left unchanged | broaden the reference in words so it covers both `msixtbl_write()` issues mentioned above rather than only the check.
- Lines 58-59 (`"rdx holds LIST_POISON1, and rax is that value minus the offset of the list member."`) place three register/macro identifiers in one sentence (D0 W11) | optionally split the register explanation into two short sentences so each carries at most two identifiers.

CHOICE: n/a

VERDICT: ready after the non-blocking changes

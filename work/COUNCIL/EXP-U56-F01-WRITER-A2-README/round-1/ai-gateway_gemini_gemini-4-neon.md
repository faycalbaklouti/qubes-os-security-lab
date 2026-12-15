BLOCKING: none
NON-BLOCKING:
- First paragraph, sentence 1 ("and the return to that guest faults"): `handle_eretu_event()` handles `#GP`, `#NP`, `#SS`, and `#PF`, but `entry_from_pv()` passes `fi->edata` only on `#PF` (`traps-RELEASE-4.22.0.c`), as the revised security-grounds paragraph now states. | Narrow the opening sentence to refer specifically to a page fault on return so it aligns with the security-grounds paragraph.
- `What goes wrong`, paragraph 3 ("A context switch saves only the register frame"): `__context_switch()` (`domain-RELEASE-4.22.0.c`) copies `CTXT_SWITCH_STACK_BYTES` both out of and back into `guest_cpu_user_regs()` without touching `fred_info`. | State that a context switch both saves and restores only the register frame, or that it neither saves nor restores the event-data slot.
- `Workaround`, sentence 4 ("All four tests in the results table below passed..."): the eight-word grammatical subject trips D0 check `S2`. | Shorten the subject before the verb by removing the table reference or moving it after the verb.
- `Check a fix`, sentence 6 ("The XTF `example`, `selftest`, `pv-iopl` and `xsa-296` tests still pass."): in addition to the noted D0 `W11` warning (four code identifiers), its eight-word subject trips D0 `S2`. | Split it into two short sentences with two test names each, or move the test names after the verb, if eliminating the remaining D0 warnings is desired.
- `How it was shown`, lead-in to the test list ("The tests are XTF tests"): bullet 4 also introduces `dom0-victim`, which is a Linux user-space C program rather than an XTF test. | Clarify in the lead-in that the tests use XTF together with a separate C victim program for dom0.
CHOICE: n/a
VERDICT: ready

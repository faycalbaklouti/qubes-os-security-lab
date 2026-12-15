# Responses to council EXP-U56-F01-WRITER-README, round 5 (prose, arbiter round)

Written by lane EXP-U56-F01-WRITER-A2 (Claude Opus 5.5), which continues EXP-U56-F01-WRITER after its host became unreachable at about 19:59Z. Round 5 was the arbiter round after four rounds and came back blocking (3 valid critiques, 4 blocking points). As the council skill asks, the author follows the arbiter on each open point: all four were accepted and fixed. The revised page goes to the confirmation round COUNCIL/EXP-U56-F01-WRITER-A2-README/round-1.

Page judged here: sha256 63c41650378d45302e7f0ad55bf096c18bb7b0c561f56f1936479fd84551fde0 (3954 words). Revised page: sha256 c7b370f77503af677f31805768af7bb36149078f2a5f5fb443dab31693f5cc33 (4004 words); 44 changed lines in diff.

Also changed without a critic asking: branch heads refreshed in the Scope table and the staging paragraph (stable-4.22 59e7e3917930, staging read at 63ff34b475b8, stable-4.21 5304bfb1577b; handle_eretu_event() byte-identical at all three and at 3ddf525d3708), and "after a hardware event from ring 3, which writes the slot itself" became "after an event from ring 3, for which the CPU writes the event data itself", matching the mail (mail round 5, Gemini 4 Neon N3).

## Gemini 4 Neon, blocking

- B1 (security grounds say every reflected faulting return leaks; only #PF passes event data): fixed. Now "If the return to the guest takes a page fault, Xen reflects that fault to the guest with stale event data as the fault address."
- B2 (HVM precondition read backwards): fixed. Now "From an HVM qube, an attacker would first have to compromise its device model, which runs in the stub domain, and then take control of the stub domain kernel."
- B3 ("Xen prints Using FRED event delivery" is wrong for the fred=0 runs): fixed. Now "With `fred=1`, Xen printed `Using FRED event delivery`. With `fred=0`, it printed `Using IDT event delivery`." Checked against every serial log in the folder: the 50 fred1 runs print FRED delivery and the 16 fred0 runs IDT delivery, with no exception.

## Gemini 4 Neon, non-blocking

- N1 ("the copy direction" refers to a copy not introduced yet): fixed. "The cause is one assignment that copies the event data in the wrong direction. With that assignment reversed in a test-only build, or with `fred=0`, the guest received none."
- N2 (sudo missing on `xl info`): fixed.
- N3 (the Run on row names only fred=1): fixed: "`fred=1`, and `fred=0` as the control".
- N4 (fred=0 and wildcat_lake not formatted as code): fixed in the text and in the fold summary (`<code>fred=0</code>`).
- N5 (long subjects; the verification/dom0 sentence reads as if the files predate the build): fixed. "Such a guest gets a page fault when it returns to an LDT code segment whose page Xen hasn't mapped yet, even with a valid LDT. The second phase of the one-vCPU test shows this." and "[`verification/dom0/`] holds the dom0 init and the guest configuration from the record of the second set. They are the last versions written there before the image of its `dom0v2-*` runs was built. The dom0 rerun below used them unchanged." Not changed to "the versions used to build the image": the record shows them as the last versions written before the build, not the build input itself; the rerun with them reproduced the result.
- N6 (four identifiers in step 3): fixed, split into three sentences.

## Gemini 4 Carbon, blocking

- B1 ("So the stale value can be any of these" claims more than was shown; events on a non-zero FRED stack level don't write that slot): fixed. Now "For a page fault, event data is the fault address. Other events carry other values, for example the pending debug bits of a debug exception, as the [comment on the event-data structure] lists. The tests saw only page-fault addresses and didn't check whether other kinds of event data can reach that slot." The mail dropped its list of untested kinds for the same reason.

## Gemini 4 Carbon, non-blocking

- N1 ("other domains" before PV is introduced): fixed, "other PV domains"; the sentence was split, since the added word put it over the length check.
- N2 (sudo): fixed, see Neon N2.
- N3 (long subjects at the LDT sentence and at "the three Xen 4.22.0 builds used for the comparison"): fixed: see Neon N5, and "Bochs calls its FRED emulation experimental. But the three Xen 4.22.0 builds differ only in that assignment, so that line decides the result."
- N4 (qualify the boot-line sentence): fixed, see Neon B3.
- N5 (code formatting and identifier density): fixed for the package name, `xl`, the XTF test names and the flags. The Bochs commit link text is plain like the other hashes. Step 3 and the arm names in "Check a fix" are split into shorter sentences, and step 4 no longer lists the four test names. Kept: bare commit hashes in prose and tables, as Xen and Qubes texts write them, and the four test names in one sentence of "Check a fix", which the reader runs by name (one W11 warning, answered in the lane notes).

## GPT 6.3 Astra, non-blocking

- N1 (the FRED boot line doesn't hold for fred=0): fixed, see Neon B3.
- N2 ("The value is usually 0" after several measurements): fixed: "The fault address the guest receives is usually 0, ..."
- N3 (first-set counts interrupt the main table): fixed. The paragraph after the table now gives only the second-set dom0 breakdown; staging and R4.4 follow, then the first-set comparison.

Not applied: none.

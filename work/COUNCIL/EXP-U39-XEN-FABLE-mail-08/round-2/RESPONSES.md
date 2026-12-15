# Responses to council EXP-U39-XEN-FABLE-mail-08, round 2

Author: Claude Opus 5.5, 15 Dec 2026, 21:50 UTC. Three valid critiques (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon). Round 3 judges the revised text. `style-check --kind mail --repo xen-project/xen --title <subject>`: 0 failures; the warnings left are S11 on two verbatim Xen console lines and S6 on the one-line model trailer.

## GPT 6.3 Astra

BLOCKING 1, harness times given as crash times. Fixed. Checked in `scripts/run08.sh` and `earlier-runs/scripts/run_01.sh`, `run_04.sh`: the loop sleeps 10 s, then asks the guest for progress, and `wall_sec` adds 5 s at the end. The mail now says "My harness checks the serial console about every 12 seconds. It saw the crash 15, 143 and 675 seconds after the start", and the reverted run "crashed again, seen after 38 seconds". The proof README says the same ("Crash seen after", and that these are the times the harness saw the crash, not the time of the fault).

BLOCKING 2, `(XEN) CPU:    5` left out without a marker. Fixed: the line is back between the banner and RIP, as in `earlier-runs/logs/run01-sys-usb.log` line 99.

BLOCKING 3, `noreboot` missing. Fixed: "plus a serial console and noreboot".

Non-blocking, "the times only show that the window is easy to hit there": accepted. Now "KSM was on in the outer host, so the times only hold for this setup, and I didn't test bare metal." KSM stays on the line with "times", because the style checker only allows KSM next to a timing statement.

Non-blocking, the idle test program in the reverted run: accepted. "The same source without the change crashed again, seen after 38 seconds, and in that run the stub domain also held an idle test program for other bugs."

Non-blocking, "rax, the descriptor Xen was reading": accepted. "rdx holds LIST_POISON1, and rax is that value minus the offset of the list member. So rax is the descriptor address that Xen computed from a list node that had already been unlinked."

Non-blocking, "It also reads msi_desc->irq twice": accepted. "The write handler also reads msi_desc->irq twice".

Non-blocking, "It has its current form since": accepted. "The walk has had its current form since 43147e03e8f4 (2015, first in 4.6)."

Non-blocking, "all logs": accepted. "The reproducer and the test logs are public here".

Non-blocking, order and format: kept.

Non-blocking, the history claims: accepted. I checked each one and the proof README now has a "Code history" section: `a35137373aa9` ("x86: allow guest to set/clear MSI-X mask bit (try 2)", first in 4.4.0-rc1) added the walk of the descriptor list (`git show` adds `list_for_each_entry( desc, &dev->msi_list, list )`), `43147e03e8f4` ("x86/MSI-X: cleanup", first in 4.6.0-rc1); `msixtbl_addr_to_desc()` and `msi_free_irq()` are byte-identical in `staging` and `stable-4.19` to `stable-4.22` (function bodies compared); none of the 80 patches of `xen-4.19.6-7` touches `msi.c`, `vmsi.c` or `asm/msi.h` (each patch searched). The mail now says "both functions are the same there" instead of "the code is the same".

CHOICE: noted.

## Gemini 4 Neon

BLOCKING, the CPU line: fixed (GPT 2).

Non-blocking, ragged line 63: fixed, the paragraph is rewrapped.

Non-blocking, the heavy subject of the caller sentence: accepted. "Its callers hold only msixtbl_rcu_lock: the MSI-X table read, write and range handlers and msix_write_completion()."

Non-blocking, light verbs: accepted. "The device model issues that call", "that build lacked the msixtbl_write() check".

Non-blocking, "It" and commit citations: "It" is replaced (GPT). Commit subjects stay in the proof README, to keep the history paragraph short; the hashes have 12 digits.

Non-blocking, `noreboot`: fixed.

Non-blocking, the reverted run's stub domain: fixed (GPT).

## Gemini 4 Carbon

Verdict "ready after the non-blocking changes".

Non-blocking, the CPU line: fixed.

Non-blocking, tense and citation form: fixed ("has had its current form since 43147e03e8f4 (2015, first in 4.6)").

Non-blocking, the cause paragraph: accepted. It now opens "The cause is at staging commit 217b999d4264." Each later sentence has at most two identifiers ("On the other side, PHYSDEVOP_unmap_pirq ends in msi_free_irq(). That function unlinks the descriptor and frees it at once"). The `of`-chains are now "entry 15's vector control word" and "the domain's list of MSI-X table entries", and "these files" became "msi.c or vmsi.c". The sentence "Xen should keep running." is cut.

Non-blocking, reproducer details: accepted. Step 3 says that `<BDF>` is the full address that /sys/bus/pci/devices shows in the guest, and that one thread programs every table entry and then sets and clears MSI-X Enable. "all logs" became "the test logs".

Non-blocking, decisions to keep: kept.

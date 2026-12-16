# OpenBSD template, tester drop 1: the USB driver could complete a transfer twice when a reply meets the transfer's timeout

The source of the USB host controller driver in the template suggests that the driver could complete the same transfer twice. The driver is `qvhci(4)`. Both a reply from the USB qube and a timeout can finish a transfer. The disassembly of the shipped kernel suggests that a second completion would write through an invalid pointer, so the OpenBSD qube would probably crash.

This was read in the published source and in the disassembly of the shipped kernel. No run tried to hit the race, and no crash was observed. The race needs a USB device attached to the OpenBSD qube with `qvm-usb`, and the worst effect that the analysis supports is a crash of that qube. So it is tagged `[bug:low]` and is not a security claim.

## Setup

| | |
|---|---|
| Source | [The source file of the driver](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/kernel/qvhci/qvhci.c) at commit `2394eb61`, shipped as kernel patch 0031 |
| Kernel | `/bsd.xen` from the template image, from the Xen kernel package 8.0.35.4 |
| Tool | GNU objdump 2.42 on an Ubuntu host |

```text
source   openbsd/kernel/qvhci/qvhci.c
sha256   3ae4605e200fe126a8b30376ba036c22eb1ec7bbe524a669cf9f4fab9259190b  bsd.xen
```

Nothing on this page was run on a Qubes system. The disassembly does not depend on timing or memory settings such as KSM. USB attach was not exercised live in either run.

## What the source does

Replies from the USB qube reach the driver through `write(2)` on its device node. The write handler looks the transfer up with USB interrupts blocked, lowers the interrupt level, and only then completes the transfer ([lines 688 to 705](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/kernel/qvhci/qvhci.c#L688-L705)):

```c
	s = splusb();
	TAILQ_FOREACH(qx, &sc->sc_pend, q)
		if (qx->id == rs.id && qx->sent)
			break;
	if (qx == NULL) {
		splx(s);
		return (0);	/* cancelled or timed out meanwhile */
	}
	...
	splx(s);
	qvhci_complete(qx, qvhci_status(rs.status));
```

The transfer's timeout handler also completes it, when the transfer is still pending ([lines 528 to 535](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/kernel/qvhci/qvhci.c#L528-L535)). The completion function does not test whether the transfer is still pending ([lines 467 to 481](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/kernel/qvhci/qvhci.c#L467-L481)). It removes the transfer from the pending list and hands it back to the USB stack, whatever its state.

So if the timeout becomes due while the write handler holds the raised level, the timeout would run when the handler lowers the level. It would complete the transfer and take it off the list. The write handler would then complete the same transfer a second time. The read handler has the same order of steps for a request that is too long ([lines 643 to 645](https://github.com/Nio692001/qubes-bsd-guests/blob/2394eb61fc8ed344264e222c86eb3087f40e5c7c/openbsd/kernel/qvhci/qvhci.c#L643-L645)).

The window is the time that the write handler spends at the raised level, plus the short gap before the completion function raises the level again. The USB qube chooses when its reply arrives, so it could try to aim replies at the moment a timeout expires. Whether that works in practice was not measured.

## What the shipped kernel adds

The disassembly in [second-run-02-usb-driver-disassembly.log](logs/second-run-02-usb-driver-disassembly.log) settles two points that the source leaves open.

First, the timeout handler would run in interrupt context. `timeout_set` stores the flag value 4, with no flag for a handler that runs in a thread:

```text
ffffffff8240898f:	48 b8 04 00 00 00 ff 	movabs $0xffffffff00000004,%rax
```

The soft clock code tests flag value 1, which OpenBSD uses for handlers that need a thread. Without that flag it calls the handler directly. Three of its lines:

```text
ffffffff82409d20:	a8 01                	test   $0x1,%al
ffffffff82409d22:	0f 85 e1 00 00 00    	jne    ffffffff82409e09 <softclock_process_tick_timeout+0x189>
ffffffff82409d8e:	e8 5d 45 f3 ff       	call   ffffffff8233e2f0 <__x86_indirect_thunk_r11>
```

Second, this kernel build poisons list links. After the removal, the completion function writes -1 into both link fields of the transfer:

```text
ffffffff82025b52:	49 c7 86 10 01 00 00 	movq   $0xffffffffffffffff,0x110(%r14)
ffffffff82025b5d:	49 c7 86 08 01 00 00 	movq   $0xffffffffffffffff,0x108(%r14)
```

A second removal would load that -1 as the next element and write to it at offset `0x110`:

```text
ffffffff82025b25:	49 8b 8e 08 01 00 00 	mov    0x108(%r14),%rcx
ffffffff82025b2c:	49 8b 86 10 01 00 00 	mov    0x110(%r14),%rax
ffffffff82025b33:	48 85 c9             	test   %rcx,%rcx
ffffffff82025b36:	74 09                	je     ffffffff82025b41 <qvhci_complete+0x51>
ffffffff82025b38:	48 89 81 10 01 00 00 	mov    %rax,0x110(%rcx)
```

That write would go to address `0x10f`. OpenBSD maps nothing that low, so the kernel would probably fault there, before it reaches the USB stack's own completion code.

## What changed between the two runs

The first run read the source only. It expected little effect from the second completion: the second list removal would rewrite the same values, and a diagnostic check in the USB stack would print a message and return. The second run's disassembly corrects that. The links are poisoned after the first removal, so a second removal would probably fault before that check is reached. The suspected race was not reproduced. Its likely effect is a crash of the qube and not a logged message.

## Proposed change

The write handler and the read handler would complete the transfer before they lower the interrupt level, so that the timeout cannot run in between. No change was written, built or tested.

## Tester drop 2

The driver and kernel patch are unchanged between tags, but drop 2 ships a new kernel build ([drop2-usb-driver.log](logs/drop2-usb-driver.log)). The write handler lowers the interrupt level before it converts the reply status and completes the transfer. The completion function still writes -1 into both link fields:

```text
ffffffff81cc343d:	call   ffffffff8190d250 <spllower>
ffffffff81cc345e:	call   ffffffff8190d250 <spllower>
ffffffff81cc346f:	call   ffffffff81cc34b0 <qvhci_status>
ffffffff81cc3482:	call   ffffffff81cc2b00 <qvhci_complete>
ffffffff81cc2b62:	movq   $0xffffffffffffffff,0x110(%r14)
ffffffff81cc2b6d:	movq   $0xffffffffffffffff,0x108(%r14)
```

By the unchanged source and these two functions, the suspected race and its likely effect are unchanged in drop 2. The timeout handler was not disassembled again.

In a live drop 2 test, a virtual storage device from a Fedora qube attached, read and detached cleanly ([checks that held](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/README.md)).

## What was not tested

- No run tried to hit the race. There is no live reproduction and no crash log.
- Whether the race can be hit in practice was not measured.
- Any effect beyond the fault described above was not analyzed.

The length checks on data from the USB qube were read in the same pass and held. They are listed with the [checks that held](../Nio692001__qubes-bsd-guests__openbsd-drop1-checks-that-held/README.md).

## Files

- [The disassembly log](logs/second-run-02-usb-driver-disassembly.log) has the commands and their output for six kernel functions. They are the write handler (its last 35 lines), the completion function, the timeout handler, the timer setup, the soft clock code and the function that lowers the interrupt level.

- [The drop 2 disassembly log](logs/drop2-usb-driver.log) has the calls in the drop 2 write handler, the stores in the completion function and the source comparison of the two tags. It is a cut of the static check log of the second drop 2 run. Markers name the sections left out, and the log was prepared as the [drop 2 notes](../Nio692001__qubes-bsd-guests__openbsd-drop2-live-checks/README.md#how-the-logs-were-prepared) say.

The order of the steps in the write handler comes from the source, because the log holds only the end of that function. The log is one section of the second run's file comparison log, with its heading reworded. The earlier sections are in the [base patches folder](../Nio692001__qubes-bsd-guests__openbsd-drop1-base-errata/README.md).

Models used: finding by Claude Fable 5.2, verification by Gemini 4 Neon, drop 2 check by Claude Fable 5.1 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, drop 2 live runs by Gemini 4 Neon and Claude Opus 5.5, drop 2 live text by Claude Opus 5.5 with review by GPT 6.3 Astra.

Written with AI assistance.

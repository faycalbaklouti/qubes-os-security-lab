# OpenBSD template, drop 1: qvhci(4) can complete a USB transfer twice when a reply meets its own timeout

Kind: bug, low. Source-only lead: read in the code, not reproduced. Not a security claim. Kept as a tracker note.

## What can go wrong

`qvhci(4)` is the new USB host controller behind `qvm-usb attach` (kernel patch 0031,
`openbsd/kernel/qvhci/qvhci.c`). Replies from the USB qube reach it through `write(2)` on `/dev/qvhci`.

In `qvhciwrite()` the transfer is looked up and filled in at `splusb`, then the priority level is dropped, and only
then `qvhci_complete()` is called:

```c
	s = splusb();
	TAILQ_FOREACH(qx, &sc->sc_pend, q)
		if (qx->id == rs.id && qx->sent)
			break;
	...
		xfer->actlen = min(rs.actual, xfer->length);
	...
	splx(s);
	qvhci_complete(qx, qvhci_status(rs.status));
```

The transfer's timeout (`qvhci_timeout`, armed with `timeout_set` in `qvhci_dev_start`) runs from the soft clock.
If it became due while the lookup ran, it runs when `splx(s)` lowers the level, completes the same transfer with
`USBD_TIMEOUT` and removes it from `sc_pend`. `qvhci_complete()` then runs a second time on a transfer that is
already off the list and already handed back to the USB stack.

The USB qube chooses when its reply arrives, so it can aim replies at the moment a timeout expires. The window is
the few microseconds of the lookup, once per transfer that has a timeout.

## What limits it

- The two completions follow each other with nothing in between, so the list links are still the stale ones and the
  second `TAILQ_REMOVE` rewrites the same values.
- GENERIC.MP is built with `DIAGNOSTIC`. `usb_transfer_complete()` then sees that the transfer is no longer queued,
  prints a message and returns.
- It needs a USB device attached to the OpenBSD qube with `qvm-usb`, which is an opt-in step.

No memory corruption was shown and none is claimed.

## Fix

Keep the completion inside the protected section, or check the transfer again after raising the level:

```c
	/* still at splusb from the lookup */
	TAILQ_REMOVE(&sc->sc_pend, qx, q);
	qx->id = 0;
	timeout_del(&xfer->timeout_handle);
	xfer->status = qvhci_status(rs.status);
	usb_transfer_complete(xfer);
	splx(s);
```

Not built or tested here (it needs the project's kernel build).

## What was checked and held

The length checks on data from the USB qube are complete: the bridge refuses `actual` above 64 KiB or below zero
and isochronous replies, the driver refuses a write above 64 KiB or one whose length does not match its header,
and the copy into the transfer buffer is `min(rs.actual, xfer->length)`.

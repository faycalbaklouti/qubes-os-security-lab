# Review: "usbip: vhci: reject out-of-range ISO IN response frames"

Patch by Yongjin Lee, posted to linux-usb on 13 Dec 2026 (Message-ID `<20261213195808.1844-1-contact@marulee.dev>`,
patchwork 15086770). Reviewed and tested on torvalds/linux `09a36f3815fa`, the base he used. The change touches
only `vhci_recv_ret_submit()` in `drivers/usb/usbip/vhci_rx.c` (23 added lines).

Mechanical checks: `git am` applies cleanly; `make W=1 KCFLAGS=-Werror drivers/usb/usbip/vhci_rx.o` builds without
warnings; `checkpatch.pl --strict` gives one warning, "Unknown commit id '04679b3489e0'", which comes from our
shallow clone: that commit is upstream ("Staging: USB/IP: add client driver", 10 Oct 2008), so the `Fixes:` tag is right.

## Line by line

`int i;` is fine.

`urb->actual_length = 0;` after a failed `usbip_recv_iso()` matches what mainline already does after a failed
`usbip_recv_xbuff()` (commit f55a3f02ab41, "usbip: clear actual_length after a failed receive"). For ISO URBs it is
not enough on its own, because usbfs recomputes `actual_length` from the frame descriptors and other drivers read
the frames directly (see "Error path" below).

`if (usb_pipeisoc(urb->pipe) && usb_pipein(urb->pipe))` limits the check to ISO IN. That is where consumers read
`transfer_buffer + offset`, so it is the right place for the reported bug. ISO OUT keeps mainline behaviour.

`for (i = 0; i < urb->number_of_packets; i++)` is safe: `usbip_pack_ret_submit()` already clamps the reply's
`number_of_packets` to the submitted count (merged in April 2026), and `usbip_recv_iso()` has rejected zero or
negative counts by this point.

The range check `offset > transfer_buffer_length || actual_length > transfer_buffer_length - offset` bounds the
offset before subtracting, so it can't wrap. It covers every frame, including frame 0, which mainline's
`usbip_pad_iso()` never checks, and the case `actual_length == transfer_buffer_length`, where `usbip_pad_iso()`
returns before any check. It tests `actual_length`, which is what IN consumers read. It does not look at the
frame's `length`, which the reply also overwrites. An offset equal to the buffer size with `actual_length` 0
passes, which is harmless for consumers that honour `actual_length` (gspca benq, named in the automated review,
checks `actual_length == SD_PKT_SZ` before it reads, so it is not affected).

The error branch (`dev_err`, `-EPROTO`, `actual_length = 0`, `VDEV_EVENT_ERROR_TCP`, `goto error`) matches how
usbip treats other protocol errors: the URB fails and the connection is reset. In our runs the device detached
and a fresh attach worked.

After the check passes, `usbip_pad_iso()` runs as before. With the destinations validated, its "bad dst" branch
can no longer fire for ISO IN. Its "bad src" branch can only fire if the 32-bit sum of `actual_length` wraps,
which needs at least 4 GiB of claimed frame data; even then every frame is in range, so nothing is read or written
outside the buffer.

## Error path

`usbip_recv_iso()` copies each reply descriptor (`offset`, `length`, `actual_length`, `status`) into
`urb->iso_frame_desc[]` before anything validates it, and the new check runs after that. When the check fails,
the URB is given back with `-EPROTO` and the server's descriptors still in place. uvcvideo ignores frames on any
non-zero status, so it is safe. snd-usb-audio is not: `snd_complete_urb()` does not skip `-EPROTO`, and
`retire_capture_urb()` copies `actual_length` bytes from `transfer_buffer + offset` for each frame (it checks
`actual_length` against `length`, but both come from the reply). With the patch applied, a UAC1 capture stream
and a reply whose frame 0 has offset 100 in a 100-byte buffer and `actual_length` 4 gives a KASAN 4-byte
slab-out-of-bounds read in `retire_capture_urb()` right after the new "frame 0 outside transfer buffer" message,
in 3 of 3 runs. usbmon shows the rejected URB as `-71:8:0:0 1 0:100:4`, that is status -71 with frame 0 still
at offset 100, length 4. Mainline's own `-EPROTO` return in `usbip_recv_iso()` ("frame actual_length exceeds
buffer") has the same shape and does not even reset the connection.

Two small changes would close it: validate all descriptors before writing any of them into the URB, or, on the
VHCI side, keep the offset and length the client submitted and take only `status` and `actual_length` from the
reply (checking `actual_length` against the submitted `length`). Our RFC v2 2/4 did the second; with it the
same reply completes as `-71:8:0:0 1 -18:0:0` (frame untouched) and there is no KASAN report.

## Compared with our RFC v2 2/4

Our 2/4 should not be applied: it fails a valid SG ISO IN request that needs no padding (Yongjin's report,
reproduced 3 of 3 runs), it has no Signed-off-by, and it rewrites `usbip_pad_iso()` far more than needed. His
patch is the better base. What 2/4 covered that his patch leaves open is listed in `gaps.md`; only the error
path above showed a memory-safety effect in testing.

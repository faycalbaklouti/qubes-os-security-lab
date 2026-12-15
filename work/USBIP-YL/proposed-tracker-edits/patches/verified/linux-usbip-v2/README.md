# Correction to patch 2/4 of this series (14 Dec 2026)

Patch 2/4, `usbip: tighten ISO descriptor checks and pad_iso error handling`, breaks a valid isochronous IN
request that uses a scatterlist and needs no padding: `usbip_pad_iso()` checks `!urb->transfer_buffer` before
its "no padding needed" return, so such a URB now completes with -EPROTO and 0 bytes instead of status 0.
Yongjin Lee reported this on linux-usb on 13 Dec 2026 and we reproduced it on mainline `09a36f3815fa` in 3 of
3 runs. The series was tested only by compiling, checkpatch and a userspace harness without a scatterlist case.
Do not apply 2/4. Yongjin Lee's signed patch `usbip: vhci: reject out-of-range ISO IN response frames` is the
better base for the VHCI side; our test results for it and the one path it leaves open are in
`proofs/linux__usbip__vhci-iso-in-replies/`.

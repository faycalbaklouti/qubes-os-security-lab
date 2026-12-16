1. A writer can report a frame size larger than the buffer it queued. The driver trusts that size when another application reads the frame, causing the kernel to attempt an out-of-bounds copy. PR #685 limits the reported frame size to the buffer capacity.

2. An application reading from a loopback device can be killed by a kernel BUG when a writer supplies an oversized `bytesused` value. This affects MJPEG and the default format before the first format change. With hardened usercopy disabled at boot, the tested read returned `EFAULT`. The tests didn't establish whether any kernel memory reached userspace.

3. The patch clamps `bytesused` in `vidioc_qbuf()` to the buffer length. Both `read()` and `QUERYBUF` then report 1,228,800 bytes in the test case.

4. Neither affected format has a fixed image size, so the buffer capacity provides an upper bound. Why the driver should clamp an invalid value rather than reject the queue request is not stated.

5. I'd check whether clamping matches the expected V4L2 behavior for an oversized `bytesused`, whether the bound comes from the driver's actual allocation, and whether valid short MJPEG frames retain their original lengths. I'd also ask for the complete `ffmpeg` reader command for run F, since the surviving instructions contain an ellipsis.

6. I skimmed or would have skipped these sentences:

   - “Each run started with a fresh VM boot on 12 Dec 2026.”
   - “Host KSM setting unknown.”
   - “No result depends on timing or memory use.”
   - “Each log shows the kernel command line.”
   - “The 12 Dec logs and scripts have these changes: In the logs, the test VM's hostname now reads `test-vm`.”
   - “The three script headers omit the internal test job's name.”
   - “The reproducer's comment no longer calls the non-KASAN guest a KASAN guest.”
   - “The omitted host scripts only booted a fresh VM per run and changed the GRUB command line for runs D and E.”
   - “The VM disk images were deleted after the tests.”

7. Yes, if I were reading the PR. I'd want to see the before-and-after results and confirm that ordinary variable-length MJPEG frames still work. This README already shows those results directly; there's no collapsed “Testing and verification” section here.

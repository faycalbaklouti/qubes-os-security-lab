# Council RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685-proof, round 2 (prose, v4l2loopback/v4l2loopback), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut README.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 64 s |
| reader README.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## README.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685-proof/round-2/cut-README.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This was seen on `main` (10231486) with MJPEG and with the default format before the first format change. Both formats have no fixed image size." WITH "On `main` (10231486), this affected MJPEG and the default format before the first format change. Neither has a fixed image size."
- REPLACE "With it, the same read returns 1228800 bytes, and the buffer's reported size is 1228800 too." WITH "The same read returns 1228800 bytes, matching the reported buffer size."
- REPLACE "All runs are from 12 Dec 2026. Each run is a fresh boot of the test VM." WITH "Each run started with a fresh VM boot on 12 Dec 2026."
- DELETE "That is the check the guest script runs. It doesn't mean the log was empty."
- REPLACE "Nobody recorded the host's KSM setting. Nothing here depends on timing or memory use." WITH "Host KSM setting unknown. No result depends on timing or memory use."
- REPLACE "Runs D and E added `hardened_usercopy=off` to the kernel command line, which each log prints." WITH "Runs D and E booted with `hardened_usercopy=off`. Each log shows the kernel command line."
- REPLACE "and the same tree with the patch applied. The two trees differ only by the patch's hunk in `vidioc_qbuf()`." WITH "and the same tree with only the `vidioc_qbuf()` hunk applied."
- REPLACE "Module SHA-256, as each log prints it for the built and the installed file:" WITH "Module SHA-256 (each log shows both built and installed files):"
- REPLACE "Only the log of run F survives, not its script. The 12 Dec test notes give its commands as follows:" WITH "Run F's log survives, but its script doesn't. Commands from the 12 Dec test notes:"
- REPLACE "The logs and scripts are the 12 Dec originals with a few comment and name changes." WITH "The 12 Dec logs and scripts have these changes:"
- REPLACE "In the three scripts, the header comments no longer name the internal test job." WITH "The three script headers omit the internal test job's name."
- REPLACE "The reproducer's comment also no longer claims a KASAN guest, which the test VM wasn't." WITH "The reproducer's comment no longer calls the non-KASAN guest a KASAN guest."
- REPLACE "The host-side scripts that booted the VM aren't here. They only started a fresh VM per run and changed the GRUB command line for runs D and E." WITH "The omitted host scripts only booted a fresh VM per run and changed the GRUB command line for runs D and E."

### Reader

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

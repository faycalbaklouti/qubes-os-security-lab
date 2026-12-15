# B2D-heads-2280-update (judge lane JQ14-B2D)

Target: https://github.com/linuxboot/heads/issues/2280 (issue, our own, 0 comments, no maintainer text to preserve).
Action: one in-place PATCH of the body at 2026-12-12T17:29:33Z. No comments posted. Title unchanged.

## Judgement (busy Heads maintainer view)
- Old live body: b03f4459 host-script harness only, "Not booted on real hardware", 5 folds, bold-colon list headers, a leaked lab path in the iso-test fold.
- planned-2280.md was accurate (claims checked against proof README, matrix_results.json, gui_usb_results.json at 60b85d4f) but its lead was one ~80-word sentence, table cells were long, and the clearest evidence (fbwhiptail before/after) was hidden in a fold.
- Applied: 2-sentence lead (what breaks, what QEMU + swtpm confirmed); plain numbered list; shorter 6-row stock/patched table; key verbatim lines visible; the fbwhiptail stock/patched pair shown side by side above the folds with a caption explaining why the stock title looks clean (the $(...) already ran); patches section and regression sentence in plain prose; one untested-scope line (physical SPI boards, hardware TPM, USB tokens); one proof link at 60b85d4f.
- Folds: 3 (GUI USB trace, initrd matrix trace + 2 console screenshots, regression). Balanced, body 12,890 chars, no /srv paths, no em dashes. Last line "Written with AI assistance."
- All 4 PNGs: HTTP 200, 1024x768, visually checked (real QEMU framebuffer).

## Title / priority
`[sec:high]` kept: QEMU runs show root command execution from media content (USB grub.cfg/BLS during menu build, renamed validly signed ISO at boot) and overwrite of /bin/lock_chip.sh before chip lock and TPM finalize, plus a Restricted Boot bypass prompt. Real-board SPI write after the exec was not demonstrated; the body only states the ordering, not a flash write.

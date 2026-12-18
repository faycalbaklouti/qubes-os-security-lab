# Fact sheet for the EXP-U35 tracker pages (FINDINGS-EXP-U35-A2, 18 December 2026)

The pages in the draft are our own tracker's pages (faycalbaklouti/qubes-os-security-lab), not a submission to another project. Every fact below comes from a file in the same patch or from a page that is already in the tracker. Raw logs and scripts in the patch are evidence and are not part of the draft.

## Must stay on the pages

- Advisory 11, first paragraph: the four security grounds (malicious guest with an amdgpu native context; it controls the GEM buffer size and the blob size; it crosses from the VM into the host VMM process; a harness showed both effects on unmodified 1.3.0 and main with libdrm mocked, nothing ran on an AMD GPU or under QEMU), then the precondition (AMD GPU, virglrenderer 1.3.0 or later built with the amdgpu renderer, QEMU 11.0.0 or later with EGL and `drm_native_context=on,hostmem,blob=on`, all off by default; only the Arch Linux package of the four checked has the amdgpu renderer).
- Advisory 11: Qubes OS isn't affected, the rating (`sec:mid`), "Am I affected?" with three tested commands and what each can't see, the workaround and how to confirm it, how to check a fix, the fix state (no fix upstream on 18 Dec, fix mailed as an RFC patch on 16 Dec, no reply recorded, list archive without December posts), the evidence lines.
- Audit notes: every finding with its verdict, kind and priority and where it went, why six aren't security issues, every corrected claim (finding 4 mechanism and withdrawn leak claim, finding 7 second effect, VMM list, rewritten fix, finding 1 bare-metal repeat, finding 2 memory figures not stated because KSM was on), the clean checks, what wasn't covered, the state on 18 Dec.
- Proof READMEs: what was shown, where it ran with versions and KSM state, the results of the three arms (unmodified, prototype fix, fix reverted), how to run it again, what wasn't tested, the list of files, the replacements made in the raw files, and where a file came from when that isn't obvious (the dom0 script recovered from the session record; the 0.1.90 log whose first line says 0.1.85).
- The final `Models used:` line and `Written with AI assistance.` of every page.

## Verdicts (later and stricter verdict wins)

| # | Finding | Verdict |
|---|---|---|
| 7 | virglrenderer amdgpu blob size not checked against the GEM buffer | confirmed, sec:mid, Qubes OS not affected |
| 1 | qubes-virtgpu-host Xen build drops the grant mapping before rutabaga writes | confirmed, bug:low, no system can run the code |
| 2 | rutabaga cross-domain cmd_size 0 loops forever, memory grows | confirmed, bug:mid, DoS only |
| 3 | rutabaga empty ring panics | confirmed, bug:low |
| 4 | rutabaga INIT with then without a channel, destroy hangs | confirmed with corrected mechanism, bug:low, leak claim withdrawn |
| 5 | virglrenderer amdgpu NULL shmem before the shmem blob | confirmed, bug:low, DoS only |
| 6 | virglrenderer 1.3.0 lacks 375e6cb9 and 9368c896 | already fixed upstream, packaging note, bug:low |
| - | amdgpu cs_submit NULL context | duplicate of open MR !1651, dropped |

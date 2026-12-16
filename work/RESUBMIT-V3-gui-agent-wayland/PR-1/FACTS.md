# FACTS: QubesOS/qubes-gui-agent-wayland#1 (revision of 16 Dec)

Title: Count only bytes read as clipboard data [bug:low]
Target branch: for-review (base f1d8c106). One commit, f30ef3e7, 1 file, +2 lines.

## Symptom (user view)

In a qube running this Wayland compositor (`qubes-compositor`, the experimental Wayland GUI agent), copying a
Wayland app's text to the Qubes clipboard with Ctrl+Shift+C can:
- put bytes the app never wrote into the Qubes clipboard (they come from unwritten space in the compositor's
  buffer; in the test they were mostly NUL bytes), or
- abort the compositor, so all of the qube's windows close and the Qubes clipboard is not updated.
It happens when the app's write to the clipboard pipe pauses exactly when the compositor's buffer is full and has
just been grown. A slow or busy app can do that; the test forces it with a small LD_PRELOAD shim.

## Who is affected and when

Users of the experimental Wayland GUI agent (not shipped in Qubes OS 4.3; no package in the R4.3 repositories).
Only on Ctrl+Shift+C from such a qube, and only when the app's pipe runs empty right after a buffer growth
(in the test: after 500 bytes, and after 32,756 bytes; these are the points where the 512- and 32,768-byte buffer
is full, minus the 12-byte message header).

## Cause

`qubes_on_clipboard_data()` (cbits/qubes_clipboard.c) grows its buffer with `wl_array_add()`, which also adds the
new space to the array's `size`. If `read()` then fails with EAGAIN, the handler returns with that space counted
as data, and the next call appends after it. The unwritten bytes are sent to the GUI daemon as part of the
clipboard; or, when the counted size is over MAX_CLIPBOARD_MESSAGE_SIZE, the assertion at the start of the next
call aborts the compositor.

## The change

Right after `wl_array_add()`, set `size` back to the number of bytes read so far, with a one-line comment. The
growth policy and everything else stay as they are.

## Why this design

The handler owns the byte count; putting it back where it becomes wrong keeps it right at every return, instead
of patching only the EAGAIN return. libwayland has no call that reserves space without counting it.

## Verification

Where: bare-metal Qubes OS 4.3.2 (Xen 4.19.6, dom0 qubes-gui-daemon 4.3.20), a throwaway Fedora 44
qube with its X11 agent stopped and each build's compositor run in its place (--xwayland=false). Three builds
of the same meson project: base for-review f1d8c106, this change f30ef3e7, and the change reverted. A GTK 3 app
owned an N-byte text; dom0 pressed Ctrl+Shift+C; the dom0 clipboard file was compared with cmp against the same
text generated in the qube, and pgrep checked the compositor.

Results (all from twl3.log on the proof page):
- writer pauses 500 ms after 500 bytes, 20,000-byte text: base and revert give 20,767 bytes, 650 of them NUL,
  first difference at byte 501; the change gives 20,000 bytes, identical.
- writer pauses 500 ms after 32,756 bytes, 40,000-byte text: base and revert dump core
  (`rv3-comp-wlbase-40000.service: Main process exited, code=dumped, status=6/ABRT`), the window is gone and the
  dom0 clipboard is not updated; the change gives 40,000 bytes, identical, and dom0 shows "Copied 40000 bytes".
- regression: 30,000- and 60,000-byte texts with a normal writer are identical on all three builds.

Decisive lines (verbatim from twl3.log):
```
######## compositor wlbase, text of 20000 bytes, writer pauses 500 ms after 500 bytes
   dom0 Qubes clipboard after Ctrl+Shift+C: source=e2e-rv3wl-src size=20767 sha256=e356178079fd054c14cab2c63ed87288b7554f28f318cce3318e06b38c379f26
   NUL bytes: 650; cmp with the text generated in the qube: expected /var/run/qubes/qubes-clipboard.bin differ: byte 501, line 15
######## compositor wlfix, text of 20000 bytes, writer pauses 500 ms after 500 bytes
   dom0 Qubes clipboard after Ctrl+Shift+C: source=e2e-rv3wl-src size=20000 sha256=4f8568058734ca460d7b3a5f75075f0713af6480d6d5fe7138d0a9b887a9e029
   NUL bytes: 0; cmp with the text generated in the qube: 
######## compositor wlbase, text of 40000 bytes, writer pauses 500 ms after 32756 bytes
   dom0 Qubes clipboard after Ctrl+Shift+C: source= size=0 sha256=e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855
   compositor alive: 0; compositor log tail:
     rv3-comp-wlbase-40000.service: Main process exited, code=dumped, status=6/ABRT
######## compositor wlfix, text of 40000 bytes, writer pauses 500 ms after 32756 bytes
   dom0 Qubes clipboard after Ctrl+Shift+C: source=e2e-rv3wl-src size=40000 sha256=45baf52d0c56845763edf00dab543e3b32951ed6c5a0ab0320121b991a633377
   NUL bytes: 0; cmp with the text generated in the qube: 
   compositor alive: 1; compositor log tail:
```
(an empty cmp result means no difference; the lab qube name e2e-rv3wl-src must be shown as `<qube>` in the body)

Untested: XWayland apps; a shipped package (none exists for R4.3).
Proof page: PROOF_URL (README.md with the full log, scripts and full-screen screenshots).

## Limits

- Not tested with XWayland apps (the compositor ran with --xwayland=false).
- The compositor was built with meson and the repository's bundled wlroots 0.16 subproject in a Fedora 44
  container, not as an RPM or DEB: Qubes builds no package of it for R4.3, and the spec needs wlroots 0.16, which
  Fedora 44 does not ship.
- The base already fails the project's werror=true build with GCC 16 (calloc argument-order warnings in other
  files and one existing one in this file); the arms were built with werror=false, and the change adds no warning.

## References

Fixes QubesOS/qubes-issues#11388

## Kind

bug:low. The extra bytes come from the same qube's compositor and reach dom0 only on the user's own copy from that
qube; no other recipient and no isolation break was shown. Experimental component, not shipped.

# FACTS: QubesOS/qubes-manager#484 (for the PR description)

Title (unchanged): clipboard: enforce size limit and update metadata on dom0 copy [bug:mid]. Kind bug; no security claim.

## What breaks
- After a qube copies an image to the global clipboard, "Copy to global clipboard" in Log Viewer doesn't replace it: the
  next paste into a qube sends the old image instead of the log text.
- This needs the image clipboard: qubes-gui-daemon and qubes-gui-agent from main (GUI protocol 1.9). The released 4.3 GUI
  packages copy only text, so stock 4.3 doesn't show the stale image.
- Log Viewer can also copy up to 1 MiB of log. With QubesOS/qubes-gui-agent-linux#278 (open), a qube's GUI agent exits when
  it receives more than 256000 bytes of text.

## Cause
- copy_text_to_qubes_clipboard() writes only qubes-clipboard.bin and .source. qubes-guid reads the type of the clipboard
  contents from qubes-clipboard.bin.metadata, which still describes the earlier image.

## The change (three commits; tests in their own commit)
1. Refuse text longer than 256000 bytes in UTF-8 with a warning, before taking the clipboard lock, as
   QubesOS/qubes-desktop-linux-manager#361 does for qui-clipboard's copy from dom0.
2. Write .metadata for a text copied in dom0, in the layout qubes-guid writes (as qui-clipboard's own dom0 copy does),
   empty the image file, and write .source last. An empty copy is recorded as cleared, as qubes-guid records an empty copy
   from a qube. The timestamp is CLOCK_MONOTONIC in milliseconds, the clock of Xorg's event times, so qubes-guid can
   order it against later copies and pastes.
3. Tests.
- No ctypes, no new helper function: the record is one module constant.

## Testing and verification (testing fold)
- Bare-metal Qubes OS 4.3.2 (Xen 4.19.6, dom0 kernel 6.18.64), memory deduplication off. qubes-manager 4.3.25 rebuilt from
  release4.3 (tag v4.3.25-1) with the three commits; its clipboard.py is byte-identical to this branch (the package of main
  needs Qubes OS 4.4 packages). Before and after: the official 4.3.25-1 package. Image clipboard: qubes-gui-daemon 4.4.0
  and qubes-gui-agent 4.4.2 built from main.
- Before (official 4.3.25-1): a qube copies a 400x300 image (.image 480000 bytes, metadata data_type 1); Log Viewer's copy
  writes .bin (471 bytes) and .source "dom0" but leaves .image and the image's metadata; the paste into another qube
  delivers the 400x300 image.
- After (the change): the same steps leave .image at 0 bytes and the metadata of dom0's 471-byte text copy; the paste
  delivers the log text.
- Official package again: the image again.
- Normal use with the change, with the 4.3 GUI packages: a Log Viewer copy that creates .metadata pastes the text.
- Normal use with the change, with the image clipboard from main: a qube's text copy after the dom0 copy pastes normally
  (qubes-guid rewrote the metadata file the copy created); copies of 65000 and 256000 bytes go through; 300000 bytes are
  refused with the warning and the clipboard files stay unchanged.
- Unit tests, run as .gitlab-ci.yml runs them: 422, 422 and 427 passed with 1 skipped for the three commits; pylint
  10.00/10. With the change reverted, 4 of the 5 new tests fail (the 256000-byte copy passes, as it should).
- Not tested: the agent exit itself (#278 isn't merged); the package of main on a live system.
- The window titles in the screenshots show the lab's test qubes: the source qube and the destination qube. A qrexec
  prompt in the middle of both screenshots belongs to another test on the same machine and is unrelated.
- Proof page: PROOF_URL

Screenshots (full screen; embed both: official first, then the change):
- Official 4.3.25-1, after the paste: the destination shows "IMAGE 400x300" and the image: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-manager__484-v3/shots/stock-paste.png
- With the change, after the paste: the destination shows the log text: https://github.com/faycalbaklouti/qubes-os-security-lab/raw/TRACKER_SHA/proofs/QubesOS__qubes-manager__484-v3/shots/patched-paste.png

## Decisive lines (trace folds), from the live log (qube names replaced by roles)
Official 4.3.25-1, after Log Viewer's copy, then the paste:
```
bytes 471 source dom0
image size 480000
{ "vmname":"source-qube", ... "sent_size":480000, ... "data_type":1, "image_width":400, "image_height":300, ... }
DST clipboard now: IMAGE 400x300 targets=image/png
```
With the change, after Log Viewer's copy, then the paste:
```
bytes 471 source dom0
image size 0
{ "vmname":"dom0", ... "cleared":0, ... "sent_size":471, "buffer_size":256000, "data_type":0, ... }
DST clipboard now: TEXT 'l2e log line 1\nl2e log line 2\nl2e log line 3\nl2e log line 4\nl2e log line 5\nl2e l' targets=STRING,UTF8_STRING
```
Normal use with the change:
```
DST clipboard now: TEXT 'source-normal' targets=STRING,UTF8_STRING
bytes 256000 source dom0
300000 bytes refused; clipboard files unchanged
```
Unit tests with the change reverted:
```
FAILED qubesmanager/tests/test_clipboard.py::test_00_copy_after_image
FAILED qubesmanager/tests/test_clipboard.py::test_01_size_limit[256001-bytes]
FAILED qubesmanager/tests/test_clipboard.py::test_01_size_limit[256002-bytes-utf8]
FAILED qubesmanager/tests/test_clipboard.py::test_02_copy_empty
4 failed, 1 passed
```

## References
- Related to QubesOS/qubes-desktop-linux-manager#361 and QubesOS/qubes-gui-agent-linux#278. No issue to close.

# PLAN (revised after round 1): revision of QubesOS/qubes-manager#484

Problem. Pasting into a qube can give the previous image instead of the log text after you click Log Viewer's
"Copy to global clipboard": the button rewrites only `qubes-clipboard.bin` and `.source`, and qubes-guid from
`main` (image clipboard; not in the 4.3 packages) still finds the old `.metadata` with `data_type` 1. Log Viewer
reads up to 1 MiB of log, so a copy can also exceed the 256,000 bytes that the pending gui-agent-linux#278 lets
an agent receive and that the pending desktop-linux-manager#361 enforces for qui-clipboard's dom0 copy.

Maintainer (marmarta, #484, 10 Dec): acknowledged the explanation ("we forgot this when adding support for
images") and asked for "the cleanest and least over-engineered solution, but ctypes is not it". Today's head
adds 286 lines (DECISION.md); the revision must be smaller. Evidence for every claim: EVIDENCE.md.

## Options considered for the stale metadata

A. Delete `.metadata`. Dropped after round 1: qubes-guid uses the metadata time to drop a late reply to an
   earlier Ctrl+Shift+C; without the file it would accept one that a newer copy had overtaken and let it
   overwrite the dom0 copy. qui-clipboard would keep its legacy path, which reports any copy of 65,000 bytes or
   more as "Global clipboard size exceeded".
B. Write the dom0 copy's own `.metadata` and truncate `.image`, as qui-clipboard's text copy does (chosen).
C. Reader-side fix in qubes-guid (ignore metadata older than `.source`): covers every writer, but another
   repository, and a new PR is out of our current scope. Tracker note.

## The change (B), in `copy_text_to_qubes_clipboard()`, under the existing lock

- Commit 1, size limit, in #361's shape: encode the text to UTF-8 once; above `MAX_CLIPBOARD_BUFFER_SIZE`
  (256000) show a translated warning and return before the lock file is opened; write the encoded bytes.
- Commit 2, metadata: after `.bin`, truncate `.image` when it exists, write `.metadata` with the 16 keys in
  qubes-guid's layout (`vmname` dom0, `copy_action` 1, `successful` 1, `sent_size` the byte count, `data_type`
  0, `buffer_size` 256000, protocol 1.9 as qui-clipboard writes), then `.source` as now. One module-level
  template string holds the layout, so there is no helper with one caller and the 16 lines read like the C
  `fprintf` list they mirror. `xevent_timestamp` is `int(time.monotonic() * 1000) & 0xFFFFFFFF`, with one comment
  that Xorg's event time is CLOCK_MONOTONIC in milliseconds. No `.xevent`: qubes-guid, qui-clipboard and gtk_utils write it
  for legacy readers, nothing in the audited repositories reads it, qubes-guid takes the time from `.metadata`
  on main and release4.3, and qubes-manager never wrote it. No umask, no other error-path change.
- About 30 changed lines in `clipboard.py`, against 115 today. Trade-off kept: a third copy of the metadata
  layout (qubes-guid, qui-clipboard, qubes-manager); qubes-manager can't import qui-clipboard's GTK writer.

## Tests, `qubesmanager/tests/test_clipboard.py` (new; no test covers clipboard.py)

One fixture points the five paths at `tmp_path`. Commit 1: one parametrized test (256,000 ASCII bytes copied;
256,001 ASCII bytes and 128,001 two-byte characters refused, the warning shown, the previous `.bin` and
`.source` unchanged). Commit 2: one test over a qube's image copy: `.bin`, `.source`, `.image` empty, and the
parsed `.metadata` (`vmname`, `data_type`, `sent_size`, `copy_action`, `cleared`, braces on their own lines,
`xevent_timestamp` from a patched `time.monotonic()`). About 45 test code lines; the file goes into
`debian/install` and `rpm_spec/qmgr.spec.in` in commit 1.

## Proof

CI's pylint, `make ui res`, Xvfb tests, coverage and screenshot jobs on main and on each commit; three arms.
Live on bare-metal 4.3.2, the 4.3.25-1 RPM against release4.3 plus the two commits, then the official RPM back
(`rpm -V` clean): with main's GUI daemon and agents, an image copy, the Log Viewer copy and a paste (stock
gives the image, patched the text); qubes-guid's own stamps before and after the dom0 copy; a qube text copy
after it; with the 4.3 GUI packages an ordinary copy and paste; the widget's notification at 65,000 and
256,000 bytes; the warning for a 300,000-byte log. Full-screen shots of each paste and of the warning.

## Maintainers' preference, with evidence

- B is the writer the maintainers already have for a dom0 text copy (fepitre, qui-clipboard 3c27009), and it
  keeps the ordering check marmarek reworked on 1-4 Dec (695240a, c057b48) working.
- S1 is Simon Gaiser's own shape (#361). Two commits: reviewers ask for one change per commit (#425).
- Least code without ctypes (marmarta); no helper with one caller (repository guide, "Avoid").

## Recommendation

B + S1 + T1 in two commits, then the shape round on the final tree and the live proof.

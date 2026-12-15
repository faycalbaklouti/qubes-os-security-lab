# FACTS for QubesOS/qubes-linux-utils#157 (prose step input; D1 fact list)

Decision: keep. The commit and its tree stay as they are on the PR: 3f04e1ca55a1b7601b3bede7eb7d60cdc1843357,
tree cd1730110f24dfa5f99a86127268b8d899b9b833, one line in `qrexec-lib/unpack.c`. Only the PR text is rewritten.

## 1. Symptom (V)
When the receiving qube refuses a symbolic link in a file copy, the sender's error names the link's target instead of
the link. The reporter's dom0 `qvm-copy-to-vm QUBE /home/user` stopped with
`qfile-dom0-agent: Cannot verify that link at "/home/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" would not be broken by copy (error type: Link has been severed)`;
that path is a regular file, and the reporter says it "is correctly copied" (QubesOS/qubes-issues#10936, Additional
information). The refused link was somewhere else in the tree, so the message didn't help find it.

## 2. Who hits it and when (V, one clause)
Anyone whose copy (qube to qube, or dom0 to qube) contains a symbolic link the receiver refuses, for example an
absolute link or one that points out of the copied directory. Refusing it is intended; only the name in the message is
wrong.

## 3. Cause (V)
In the receiver, `process_one_file_link()` passes the link's target to `do_exit()` as the name of the failing file;
every other error in that function passes the link's own path, and the sender prints the returned name as the link's
location ("Cannot verify that link at ...").

## 4. The change (V)
Return the link's path for a refused link, like the other errors in that function.

## 5. Why this design (F or X; a maintainer is unlikely to ask)
- One argument in the function that picks the name. Changing the sender to print both names would need a second name
  in the protocol for a message that needs one.
- What the receiver accepts or refuses doesn't change, nor the error codes. Both strings come from the sender, which
  sanitizes the returned name before printing it (`sanitize_remote_filename()`).
- The same call reports every refusal by the symlink check, so each of them now names the link: observed live for an
  absolute link (ENOLINK) and for a link whose target has a forbidden character (EILSEQ, message "Forbidden character in
  file or link target. Name might look somewhat like ..."); by reading the code for a bad link name (EILSEQ) and a
  top-level link (ENOLINK). For the forbidden-character case the message now shows the link instead of a sanitized
  spelling of the target.

## 6. Verification (V: one or two sentences, one link; F: the traces)
- Earlier proof (QubesOS__qubes-issues__10936, nested Qubes OS 4.3.2 lab, KSM on at L0, nothing timing-related): dom0
  `qvm-copy-to-vm` of the reporter's tree; receiving qube with the official 4.3.19 package and with a stock 4.3.20 build
  printed the target, with the patched build the link (`user/Desktop/Terminal.desktop`), exit status 67 in all three;
  allowed copies (move, unsafe name with allow-all-names, relative links, dom0 to qube) still worked;
  `make -C qrexec-lib check` passed on main and on the branch. That lab built the same one-line change
  cherry-picked on release4.3 (460d4ee3); the lane's commit on main, c90625c5, has the same tree as the PR's signed
  3f04e1ca (judge record IF2-10936-new-pr). In that run only directories arrived before the refusal (the sender
  walked `Desktop` first); in the reporter's copy and in the new run below the regular file arrived.
- New: official, fixed and reverted package in one receiving qube on bare-metal Qubes OS 4.3.2 (PROOF_URL, proof
  folder QubesOS__qubes-linux-utils__157-reverted-run): official 4.3.19, then 4.3.19 with the commit, then with the
  commit reverted (tree equal to v4.3.19). Results in section 6a.

## 6a. Results of the official, fixed and reverted runs (bare-metal Qubes OS 4.3.2, KSM off, one receiving qube on fedora-44-xfce, dom0 sender
`qvm-copy-to-vm`; packages built from the spec with the commit on v4.3.19 and with it reverted)

| Receiving qube's qubes-utils-libs | Absolute link (ENOLINK) | Link target with a forbidden character (EILSEQ) |
|---|---|---|
| 4.3.19-1.fc44 (official) | `Cannot verify that link at "/root/test/t157/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" ...`, exit 67 | `... Name might look somewhat like "x_y"`, exit 84 |
| 4.3.19 with the commit | `Cannot verify that link at "user/Desktop/Terminal.desktop" ...`, exit 67 | `... Name might look somewhat like "bad/sub/link"`, exit 84 |
| 4.3.19 with the commit reverted | same as official | same as official |

In all three, an allowed relative link in a directory copied with exit status 0 and was recreated, and in this tree
the regular file the absolute link points to arrived before the copy stopped, as the reporter describes (the walk
order decides that). Logs: logs/runs.log in the proof folder; folds ready in its traces.md.

## 7. Limits (V: at most one)
- Not tested: a Debian receiver with the change (same `unpack.c`); only Linux senders.

## 8. References
- `Fixes QubesOS/qubes-issues#10936` (user-reported by unman; no other PR or assignee on the issue when filed).
- Title: `qrexec-lib: name the refused symlink, not its target [bug:low]` (the commit subject plus the tag).

## 9. Models (for the `Models used:` line)
finding: none (reported by a person); verification: Claude Opus 5.5 (lane IF2, 13 Dec; and this lane, 15 Dec);
patch: Claude Opus 5.5 (lane IF2, per RESUBMIT-ATTRIB/attribution.json; kept unchanged); review: GPT 6.3 Astra and
the critics named in the council record RESUBMIT-CODE-linux-utils-w2-PR157; text: the prose step.

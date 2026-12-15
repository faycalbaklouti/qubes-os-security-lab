# FACTS: BawdyAnarchist/quBSD#14 (D1 fact list for the prose step)

Sources: the final diff (PR head `286891d`, tree `30ed3291`, unchanged since 12 Dec and kept, see DECISION.md), the proof README at tracker commit `05c121f`, the code at `main` `54b18b3`, and this lane's checks (`logs/`). Each line ends with a placement hint (V visible, F fold, P proof folder only, X drop); the prose step decides. D2.1 allows a one-commit PR to reuse the commit body plus one verification sentence. Written by Claude Opus 5.5, 15 Dec 2026.

Proof link: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md

Title (unchanged): `xephyr-xclip: clear Ctrl/Shift state on key release [sec:low]`, the commit subject plus the tag. A separate queue item (`PRIORITY-REJUDGE-20261215-BawdyAnarchist-quBSD-13`) retitles #13 to `Jailed apps can read the clipboard via xephyr-xclip without a paste [sec:low]`, so the issue and this PR share the tag.

Code permalinks at `main` `54b18b3` (`main`'s `c_code/xephyr-xclip.c` is the same file the proof tested as stock):
- release branch with the bug: https://github.com/BawdyAnarchist/quBSD/blob/54b18b3e43da411257cf0e02630ec0b2e6949cee/c_code/xephyr-xclip.c#L769-L773
- `COPY_LEASE_MS` and `PASTE_XI_MS`: https://github.com/BawdyAnarchist/quBSD/blob/54b18b3e43da411257cf0e02630ec0b2e6949cee/c_code/xephyr-xclip.c#L70-L71 (the lease check multiplies by 1000, line 169, so the lease is 20 seconds)
- the paste check: https://github.com/BawdyAnarchist/quBSD/blob/54b18b3e43da411257cf0e02630ec0b2e6949cee/c_code/xephyr-xclip.c#L791
- the spec's "Isolation by Design": https://github.com/BawdyAnarchist/quBSD/blob/54b18b3e43da411257cf0e02630ec0b2e6949cee/c_code/xephyr-xclip-spec.md?plain=1#L123

## Symptom

- S1 After the user has pressed Ctrl once, typing a plain `v` in the focused Xephyr nest hands the clipboard to that nest as if the user had pressed Ctrl+V. Shift and `Insert` behave the same way. [V; sentence 1 must name no file, function or variable (D2.1)]
- S2 The data is text the user copied in another nest, that is, in another jail. The nest gets it only if it asks for CLIPBOARD within 50 ms of the keystroke (`PASTE_XI_MS`). [V]

## Who hits it, and when

- W1 Users who run `xephyr-xclip`, quBSD's clipboard broker between the Xephyr nests of GUI jails. It is opt-in: the user builds it by hand from `c_code/` and starts it from xinitrc, as its file header says (`while sleep 4 ; do xephyr-xclip; ; done &`). The installer doesn't build or start it. [V as one clause, in the grounds]
- W2 The stuck flag lasts until the broker restarts: the first Ctrl press of the session is enough, and copying with Ctrl+C is one. [V as one clause]
- W3 The broker serves a request only from the focused nest, and only during the copy lease, 20 seconds after a copy (line 70 and line 169). [F, or V as one clause with the permalink]
- W4 The bug came with `7f33a8b` (1 Aug 2025, "Bug fixes and script rename"), which moved the flags into `g_clip`. The broker's first version, `605900a` (28 Jul 2025), set them to 0 on release. [F or X]

## Security grounds (D4.1; first lines of the body, before any code name)

- G1 Attacker: a program running in a GUI jail whose Xephyr window the user is typing into. It controls an X client of that nest and can ask the nest for CLIPBOARD at any moment. [V]
- G2 Boundary: it can read what the user copied in another jail's nest, without a paste. The broker exists to stop this: its spec says the host-keyboard check "prevents a malicious (but focused) jail from stealing clipboard data without a legitimate, user-initiated paste action" (spec permalink above). [V]
- G3 Precondition: the user runs the opt-in broker (W1), copied something in another nest less than 20 seconds ago, has pressed Ctrl at least once since the broker started, and types a `v` in the jail's window. Shift (any capital letter) and then `Insert` works the same way. The jail's request must arrive within 50 ms of that key. A focused X client receives the key events typed into it, so it can time the request; that is an inference from how X delivers keys, not something the test showed (the test sent the request right after the key). [V as one or two sentences; the inference only with "can", D4.3]
- G4 Shown: with the real broker on FreeBSD 14.5, Xvfb as the host display and two Xephyr nests, the second nest read the text copied in the first after Ctrl was pressed and released and a plain `v` was sent, in 3 of 3 runs. With this PR it was denied in 3 of 3 runs. Shift then `Insert` gave the same results. [V, one sentence]

## Cause

- C1 The broker follows Ctrl and Shift through the host X server's XI2 raw key events, in `process_x_events()`. The key-release branch sets `ctrl_dn` and `shift_dn` to 1, like the press branch, so after the first press they never go back to 0. The check for `v` and `Insert` then passes as if the modifier were still held. [V]

## The change

- X1 The two assignments in the release branch now set 0. Two lines in one file. [V, can join C1]
- X2 No other behaviour changes: Ctrl+V, Shift+Insert and middle-click paste, copy detection, the clipboard following focus, and the lease are untouched. [V as one clause, or X]

## Why this change (only if a maintainer would ask)

- Y1 The release branch is the only code that clears the flags, and its comment says "Reset after release". Asking the X server for the modifier state on each key, or tracking left and right keys separately, would need more code and a design change the bug doesn't need. [X unless a maintainer asks]

## Verification

- V1 FreeBSD 14.5-RELEASE-p5 amd64 in a VM, Xvfb `:0` with bspwm as the host display, Xephyr nests `:11` and `:12`, `xdotool` for the host key events, `xclip` for the copy and the request. Both builds use the file header's debug command, `cc -DDEBUG -Wall -Wextra -Werror -std=c11` (FreeBSD clang 21.1.8), with no warnings. Each try copies a string in `:11`, focuses `:12`, sends the keys and asks for CLIPBOARD from `:12`. Each case ran 3 times with the same result. [V, one or two sentences; versions F]
- V2 The one table (D1.3, at most three rows visible) [V]:

| Keys before the paste request | `ff1a077` | this PR |
|---|---|---|
| Ctrl+V | served | served |
| Ctrl pressed and released, then plain `v` | served | denied |
| Shift pressed and released, then `Insert` | served | denied |

- V3 The other rows (no key, Shift+Insert, plain `v` with Ctrl never pressed) gave the same result on both builds: served for Shift+Insert, denied for the other two. [F; the current body's table has five rows]
- V4 The test ran on `ff1a077` on 12 Dec. `main` is now `54b18b3`, and `c_code/xephyr-xclip.c` hasn't changed (blob `076d9a39` on both); the PR's file is the tested fix (blob `b9da3c19`). [X, or one clause such as "`main` hasn't changed the broker since"]
- V5 Folds: the current body's two `<details>` blocks (before: `ff1a077`; after: this PR) hold the verbatim output of `clip-main.log` and `clip-fix.log` at `05c121f`. Keep one fold per run. [F]
- V6 The repository has no tests and no CI; the broker is built by hand. [X]

## Limitations

- L1 Not tested with a real Xorg session or a real jailed GUI app: Xvfb and `xdotool` drive the same XI2 raw events. quBSD was set up by hand, not with its installer. Both are stated on the proof page. [V, one sentence]
- L2 Middle-click paste and lease expiry weren't exercised; the diff touches neither. [F or X]
- L3 Both Ctrl keys share one flag (and both Shift keys another), so releasing one while the other is held clears it and the next `v` is denied. That fails closed and was the same before the bug. [X unless a maintainer asks]

## References

- `Refs #13` [V, trailer]. Not `Fixes`: #13 stays open for the question about host-side `chflags` following rootjail symlinks, asked in our comment of 12 Dec (https://github.com/BawdyAnarchist/quBSD/issues/13#issuecomment-7655564174).
- The proof README link above [V].
- The spec permalink for the grounds [V].
- `605900a` and `7f33a8b` [F or X].

## Models (for the `Models used:` line; from RESUBMIT-ATTRIB `attribution.json` and this lane)

- finding: unknown (the attribution record names no finder; it was found in the 9-12 Dec expansion passes)
- verification: Claude Opus 5.5 (the FreeBSD runs of 12 Dec)
- patch: Claude Opus 5.5 (12 Dec). Claude Opus 5.5 wrote it again from `main` on 15 Dec, byte-identical, and the code is kept.
- review: the shape round in `COUNCIL/RESUBMIT-CODE-BawdyAnarchist-quBSD-14/round-1` by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon; the 12 Dec rebase was reviewed by Claude Opus 5.5.
- text: the prose step's model. The body now on the PR has text by Claude Opus 5.5, Gemini 4 Carbon and Gemini 4 Neon (attribution record), so it is written again from these facts (D2.9), not edited.

## What the current body gets wrong (for the prose step)

- Sentence 1 names `ctrl_dn` and `shift_dn` (D2.1 item 1).
- There is no security-grounds opening in the D4.1 form (attacker, boundary, precondition with how common it is, what was shown).
- The second paragraph is PR history: the dropped hunks, the rebase, the old head's `chflags` bug (D2.5, D2.9).
- There is no `Models used:` line before `Written with AI assistance.` (D2.1 item 5).

## Keep out (X)

- Lab details: AWS, the KVM host, KSM, the host UUID, lane and item IDs, our tool names.
- The PR's history (see above).
- The `chflags` and rootjail-symlink question: it lives on #13.
- The spec's "10-second lease" against the code's 20 seconds: a mismatch in upstream text, not this PR.
- The maintainer's LLM instructions in the spec: they are evidence for this lane's decision, not material for the PR.

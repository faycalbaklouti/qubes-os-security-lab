# Plan: priority re-judge of three [sec:high] items (PRIORITY-REJUDGE-20261215)

Problem: three of our open items carry `[sec:high]`, which maintainers read as `P: major` when they label from titles. A 14 Dec review flagged them: BawdyAnarchist/quBSD#13 because upstream fixed the items that made it high, QubesOS/qubes-issues#11368 and QubesOS/qubes-gui-daemon#198 because later runs seemed to bound the leak at about 8 s.

## Evidence checked

- quBSD `main` at `54b18b3` (14 Dec): items 1, 2 (names), 4 and 5 are fixed (`b934f99`..`ead4e21`, `ff1a077`, `2f23ecd`, `e1a07c9`); `d2f7fdf` also closed the `/compat` symlink case we asked about on 12 Dec. Still open: item 3 (`c_code/xephyr-xclip.c` lines 771/773 still set `ctrl_dn`/`shift_dn` to 1 on release; that is PR #14, `[sec:low]`), host-side `chflags -fR schg` through a rootjail's `/usr/local` symlink (host directories become immutable; no code execution, nothing read), and item 6 (zvols mounted `rw` without `nosuid,noexec`, hardening).
- #198's table: in all 6 stock runs the detach took effect 7.6-8.0 s after it. `l2pa_guest.c` counts its 14 s slow phase from its own start, and `t198e.sh` detaches about 7 s after starting it, so the 8 s is what was left of the test's stall. The revision proof (tracker `a1ef3c18`, `proofs/QubesOS__qubes-gui-daemon__198-revision/README.md`) says so ("8,227 ms after the detach, when the qube reads again") and adds the stronger case: a qube reading 37 kB/s for 70 s kept `/audio-input/<qube>` at `1` for 64 s and got all 5 s of the audio played after the detach, in 4 of 4 runs on `main`. The 11 Dec run in #11368 shows the same (no detach logged until the test closed the vchan, 881,856 bytes).
- With the qube's own PipeWire agent stopped, the detach is late on `main` too, but no audio from after it reached `parecord`: the leak needs a qube that controls its side of the vchan, which is the attacker assumed here.
- Maintainer labels on #11368: `P: default`, `needs diagnosis`, `C: audio`, `affects-4.3`, `pr submitted`; no `security` label. The one maintainer comment (DemiMarie on #198: "pacat-simple-vchan certainly should not block") gives no severity view.

## Decisions

1. quBSD#13: `[sec:high]` -> `[sec:low]`. Kind stays `sec`: item 3 (a client in a focused nest reads the clipboard without a paste) is still open, and #14, its fix, is `[sec:low]`; an issue and its fix share the tag. Don't close it in favour of #14, because the open `chflags` question and item 6 are not in #14.
   - Option a: change the tag only. Option b: retitle to what is left ("xephyr-xclip paste gate stays open after Ctrl/Shift release; host chflags follows rootjail symlinks").
   - Preferred: a. The maintainer is fixing from this issue as filed, our 12 Dec comment already says what is fixed and what is left, and the repository uses no labels, so there the title mainly identifies the thread; a new title mid-thread reads like a new issue.
2. qubes-issues#11368: `[sec:high]` -> `[sec:mid]`. Grounds: a compromised qube that the user had given the microphone keeps getting audio recorded after the user detaches it, for as long as it reads slowly (64 s shown), while the devices widget and `qvm-device mic ls` show it detached; default dom0 audio. Not high: the qube had the microphone already, nothing reaches dom0 code or another qube's data, no maintainer has confirmed it (`needs diagnosis`), and no regression is shown. Not low: default setup, a common device, the user sees "detached" and has no reason to act, and the qube decides how long it lasts.
   - Wording: don't narrow it to "about 8 seconds"; that was the test's stall, not a limit.
   - Option a: change the tag only and keep `pacat-simple-vchan: detached qube keeps capturing live microphone audio by stalling vchan port 4714`. Option b: one edit that also drops the `component:` prefix (qubes-issues rule: maintainers set `C: audio`) and "live" (a slow reader gets the audio late), giving the title "A qube keeps getting microphone audio after \`qvm-device mic detach\` if it stalls its audio vchan [sec:mid]" (the command in backticks on GitHub).
   - Preferred: b. Same claim and condition, plainer, and one "changed the title" event instead of two, since a later rework would drop the prefix anyway. Precedent: SEC-KIND-XFAM changed the tag and the title of qubes-issues#11363 in one edit on 14 Dec; the issue study behind the title rule found a `component:` prefix on 10% of human titles and 58% of ours.
3. qubes-gui-daemon#198: `[sec:high]` -> `[sec:mid]`, tag only; a PR title is its commit subject plus the tag. The pending revision (queue item RESUBMIT-CODE-gui-daemon-198) changes the subject and takes its tag from this judge. If it goes out first, this item fails its old-title check and is moot; if the orchestrator sends it soon, it can carry `[sec:mid]` and this item can be dropped, so the PR's title changes once.
   - The #198 body and its first proof README say "about 8 more seconds", which understates the evidence. The revision's new body (written from its FACTS.md) replaces it, so there is no body edit here; it is noted for that lane.

All three are title-only `retitle` items with the exact current title as `old_title`; the executor refuses if the live title differs. Bodies are not touched.

## Decision after round 1 (answers in COUNCIL/PRIORITY-REJUDGE-20261215-titles/round-1/RESPONSES.md)

- quBSD#13: option a, tag only, `[sec:low]`. The kind rests on item 3 alone (cross-nest clipboard read, fixed by #14 `[sec:low]`). The `chflags` question and item 6 are not security grounds.
- qubes-issues#11368: option b, one edit to `Detached microphone keeps sending audio to a qube that reads slowly [sec:mid]` (67 characters before the tag). The priority reason is the triager's own: andrewdavidwong set `P: default` (which `:mid` maps to) and no `security` label on 11 Dec, a day before we added `[sec:high]`.
- qubes-gui-daemon#198: tag only, `[sec:mid]`, paired with #11368 (apply both in one pass or neither). If RESUBMIT-CODE-gui-daemon-198 is applied first or in the same pass, its new title ends with `[sec:mid]` and this item is superseded.
- Items: kind `retitle`, applied by a judge by hand (no executor takes the kind), with `old_title`, `old_title_sha256` and `old_body_sha256` from the live read at 11:01 UTC on 15 Dec; the PATCH sends only `title`.
- Handoffs, in SUMMARY.md: the #198 body and the unqueued qi-3 draft for #11368 still state the 8 s bound and must be rewritten from the a1ef3c18 facts.

## Decision after round 2 (answers in COUNCIL/PRIORITY-REJUDGE-20261215-titles/round-2/RESPONSES.md)

- quBSD#13: option a is dropped. The tag-only title kept fixed host-root `eval` paths in the headline next to `[sec:low]`. New title: `Clients in a Xephyr nest can read the clipboard when the user types v [sec:low]`, the one security problem still open (item 3, fixed by #14). The item holds if #14 is merged or item 3 is otherwise fixed.
- qubes-issues#11368: `Qube can keep recording from a detached microphone by reading slowly [sec:mid]`. The qube is the agent, the audio is recorded after the detach, and no duration is stated.
- qubes-gui-daemon#198: tag only, `[sec:mid]`, unchanged. The revision's new subject should use the issue's term (a qube that reads slowly).
- Items: both audio titles are checked before either write. Each item is applied alone when the revision has already set the #198 tag. Title files are byte-equal to `new_title`, with no trailing newline.

## Decision after round 3 (answers in COUNCIL/PRIORITY-REJUDGE-20261215-titles/round-3/RESPONSES.md)

- quBSD#13: `Jailed apps can read the clipboard without a paste via xephyr-xclip [sec:low]`. The bug is only in the optional `xephyr-xclip` daemon: the installer doesn't build it, and the default i3 bindings use `qubsd_xclip`, which has no such key tracking. That also supports low.
- qubes-issues#11368 and qubes-gui-daemon#198: titles unchanged from round 3.
- Paired items: every check of both items (open state, title hash, activity, the #198 head) runs before either PATCH. After a failed write, the judge retries only if the remaining item still passes, and otherwise holds and reconciles.

## Decision after round 4 (clean; answers in COUNCIL/PRIORITY-REJUDGE-20261215-titles/round-4/RESPONSES.md)

- quBSD#13: word order only, so the daemon phrase attaches to the reading: `Jailed apps can read the clipboard via xephyr-xclip without a paste [sec:low]`. Its item also requires #14 to be open and unmerged with no comment by others.
- qubes-issues#11368: its item stores the live labels (`labels_seen`). The judge holds if the `P:` label changed or an `R:` label was added.
- Round 5 runs on the exact final files, so what is queued equals the last clean round's artifacts.

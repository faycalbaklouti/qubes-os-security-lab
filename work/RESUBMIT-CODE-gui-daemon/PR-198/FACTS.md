# Facts for the text of QubesOS/qubes-gui-daemon#198 (revision of 14 Dec 2026)

For the prose step. Written by Claude Fable 5.2 on 14 Dec 2026 from the final diff (tree `8d6de2cc`), the proof page and the logs in the proof folder. The thread was read again at 21:46 UTC. Nothing here is taken from the body now on the PR.

Each line is one fact with a suggested place: V visible, F fold, P proof folder only, X drop. The letter in brackets is the reason a visible fact has: S symptom, C cause, W why this fix, T verification, L limit, R reference, Q question for the maintainers. Every number is in the file named with it.

`https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md` stands for the proof folder once the judge has published it: `proofs/QubesOS__qubes-gui-daemon__198-revision/` in the tracker. In this lane it is `proof-for-publish/QubesOS__qubes-gui-daemon__198-revision/`.

## The change as it is now

- One commit, tree `8d6de2cc280870e02e35d5451f28c1c491e15bbf`, parent `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`, unchanged at 21:46 UTC). The commit id is in `push.md`. It replaces the PR's only commit, `be749abed84779afb1b1f3f619898ee04b4b6116`.
- Diff against `main`: 2 files, 41 insertions, 33 deletions; without whitespace changes (`git diff -w`) 18 insertions, 10 deletions. The PR head has 178 insertions and 38 deletions.
- `pulse/pacat-simple-vchan.c`: both vchans are opened in non-blocking mode; `send_rec_data()` writes what fits, keeps its position in the fragment when the vchan is full, and loops over the queued fragments. `pulse/pacat-simple-vchan.h`: one field for that position.
- Commit subject: "pulse: wait for record vchan space in the main loop". The PR title today is "pulse: disconnect mic stream on detach when vchan stalls [sec:high]"; with the revision it becomes the new subject plus the tag.
- Commit message: `PR-198/commit-msg.txt`. Its first sentence names no file or function, so the text may start from it (D2.1).
- Kind and priority: the title carries `[sec:high]`. The issue has `P: default` and no `security` label. The priority judge should look at the tag again with the grounds below; this lane did not change it.

## Security grounds (D4.1), each slot from evidence

| Slot | Fact | Source |
|---|---|---|
| Attacker | A compromised qube that has the microphone attached. It controls how fast it reads the recorded audio from its vchan. | the test program, `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/kit/pa_guest.c` |
| Boundary | The user's decision in dom0 to take the microphone away from that qube (`qvm-device mic detach`, or the devices widget). The qube gets audio recorded after that decision. | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/README.md`, "Result: three runs" |
| Precondition | The user attached the microphone to that qube before. Attaching is a per-qube choice; no qube has the microphone by default. | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/kit/t198f.sh`, `mic_case` |
| Shown | On Qubes OS 4.3.2 with packages built from `main`: a qube reading 37 kB/s got the 5.0 s of audio played after the detach (881,852 bytes), and `/audio-input/<qube>` stayed `1` for 64 s. A qube that read nothing, while the microphone was detached and attached again, got the 3.0 s recorded in between (529,052 bytes). With the revision it got 0 bytes in both cases, and the setting became `0` within 30 ms. Same with the older agent's ring sizes. | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/logs/run-main-revision-main.log`, `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/logs/run-legacy-rings.log` |

Limits of the claim:

- Audio already written to the vchan before the detach stays readable by the qube (64 KiB with the PipeWire agent, about 0.4 s).
- With the qube's own PipeWire agent stopped during the detach, the setting is late on `main` too, but no audio recorded after the detach reached the application in that run (fact 13).

## Fact list

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | A qube can receive audio recorded after the user detaches the microphone, if it stops reading the recorded audio or reads it slowly. | V [S] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/README.md`, table "Result: three runs" |
| 2 | Who: any qube the microphone is attached to. `qvm-device mic detach` returns, but the recording stream stays connected and `/audio-input/<qube>` in QubesDB stays `1`. | V [S] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/logs/run-main-revision-main.log`, cases `rcmain-slow37k-long`, `rcmain-reattach` |
| 3 | Cause: while the qube doesn't read its record vchan, `pacat-simple-vchan` waits inside `libvchan_write()` and misses the QubesDB change from the detach. | V [C] | `send_rec_data()` on `main` |
| 4 | The change: the record vchan is non-blocking; `send_rec_data()` writes what fits and returns to the main loop. The rest waits in the recording stream's queue, and `vchan_rec_callback()` sends as much of it as fits when the qube reads. | V [W] | diff |
| 5 | Why the loop over queued fragments: with a write that can stop early, a backlog builds in the stream's queue; one fragment per callback, as on `main`, would keep that backlog. | V [W], one clause, only if a maintainer would ask | diff |
| 6 | Why the playback vchan too: a qube can take back playback data it announced, and a blocking read then waits in the same main loop. That comes from reading libxenvchan (`tools/libs/vchan/io.c`); no run showed it on `main`. | V [W], one clause | commit message; round-3 council |
| 7 | `-b` keeps its meaning for the data: nothing is discarded while the stream's queue has room; it holds up to `maxlength`. `-n` still discards. | V [W], one clause | commit message; `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/README.md`, must-keep `-n` row |
| 8 | Demi Marie Obenour on the PR, 14 Dec: "That actually might fix some other audio-related issues.  pacat-simple-vchan certainly should not block." No request, no reply owed. | X in the body; context for the judge | https://github.com/QubesOS/qubes-gui-daemon/pull/198#issuecomment-7706639237 |
| 9 | Live result, the table: three runs on bare-metal Qubes OS 4.3.2 with RPMs built from `main`, from the revision and from `main` again. | V [T] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/README.md`, "Result: three runs" |
| 10 | Slow reader (37 kB/s for 70 s), 5 s of marker after the detach: 881,852 marker bytes on `main`, 0 with the revision, 881,850 on `main` again; `/audio-input/<qube>` `0` after 64,178 ms, 24 ms, 64,043 ms. | V [T] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/logs/run-main-revision-main.log`, cases `*-slow37k-long` |
| 11 | No reads, detach, 3 s of marker, attach again, then read: 529,052 marker bytes on `main`, 0 with the revision, 529,052 on `main` again. | V [T] | same log, cases `*-reattach` |
| 12 | The same cases with the older PulseAudio agent's ring sizes (8192 bytes for recorded audio): slow reader 881,852 / 0 / 881,852; reattach 529,052 / 0 / 529,052. | V [T], one clause | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/logs/run-legacy-rings.log` |
| 13 | The qube's own PipeWire agent stopped during the detach: `/audio-input/<qube>` `0` after 8,232 ms on `main`, 14 ms with the revision, 8,275 ms on `main` again; `parecord` got no audio from after the detach on any build. | F | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/logs/run-real-agent.log` |
| 14 | Built as shipped: RPMs from `rpm_spec/gui-daemon.spec.in`, installed with rpm; the official 4.3.20-1 packages installed again at the end, `rpm -V` clean. | V [T], a few words; details F | log tails; `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/kit/rpmb.sh` |
| 15 | Must keep working, same on `main` and the revision: recording and playback with the qube's own agent, detach and attach with it, a slow reader and a 3 s stall without a new step in the audio (also with the older ring sizes), `-n` discarding (216 "Overrun" lines on both), PipeWire restart in dom0, the Python microphone tests (9 of 9). | V [T], one clause; table F | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/README.md`, "Must keep working" |
| 16 | `paplay` in the qube ran its 3 s without an error on both builds; whether the samples reached the dom0 sink was not checked. | P | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/logs/run-main-revision-main.log` |
| 17 | With the qube's own agent stopped for 30 s while `parecord` records, a marker played 8 s later arrived without added delay: 11 ms more on `main`, 24 ms less with the revision. | F | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/logs/run-real-agent.log` |
| 18 | Behaviour that changes beyond the bug: after a long stall the test program gets the audio queued meanwhile, up to `maxlength` (4 MiB in the PipeWire setup tested, about 24 s): 4,777,984 bytes after 35 s without reads, against 608,256 on `main`. | V [L], one clause (D2.3) | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/logs/run-main-revision-main.log`, cases `*-long` |
| 19 | pacat's memory in that case: RSS 6.6 MB growing to 12.9 MB and flat from 25 s on; CPU time 0.63 s in 35 s. | F | same cases |
| 20 | `make all BACKEND_VMM=xen` with `-Werror` and `black -l80 --check` pass on `main` and on the revision; the repository has no C tests. The revision also builds with qubes-gui-daemon#200 applied on top. | V [T], a few words | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/logs/ci-checks.txt` |
| 21 | The one thing a reviewer would assume was tested and wasn't: the older PulseAudio agent itself (`pulseaudio-qubes`); only its ring sizes were used, with the test program. Also not run: `qubes.tests.integ.audio`, an AudioVM other than dom0, PulseAudio in dom0, a real microphone, Debian-based qubes. | V [L], the first item; rest P | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/README.md`, "Not covered" |
| 22 | Test system: bare metal, Xen 4.19.6, KSM off, PipeWire 1.2.8 in dom0. The times come from a 20 ms poll. | F | log headers |
| 23 | Backport: the commit cherry-picks cleanly onto `release4.3` (`0542143`, version 4.3.20). The runs used builds of `main` on a 4.3.2 system. | V [R], one clause | `PR-198/SHORTSTAT.txt` |
| 24 | Not addressed: a qube that floods vchan events may keep the main loop from reading the QubesDB watch. Present on `main`, not shown in a run, kept as a tracker note. | P; one clause only if asked | `TRACKER-NOTES.md`, note 5 |
| 25 | Question 1 for the maintainers: should the `-b` and `-n` help lines ("always block" / "never block on vchan I/O") change, now that neither waits in the vchan? | V [Q], one sentence | `pacat-simple-vchan.c` `usage()`; round-4 council, all three critics |
| 26 | Question 2: should the recording stream get a smaller `maxlength`, so less old audio waits after a long stall? | V [Q], one sentence | fact 18; round-4 council, Fable point 7 |
| 27 | Reference line: `Fixes QubesOS/qubes-issues#11368`, in the commit message and in the PR text. | V [R] | commit message |
| 28 | Proof link: `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/README.md`, one link. | V [R] | judge's publish step |

Visible limits: fact 21 (first item) is the one untested item, fact 18 the one behaviour change. Facts 24 and 16 stay out of the body (D6 row 5).

## One example (D1.3)

The table of fact 9, three rows at most: the slow reader's marker bytes, the reattach case's marker bytes, and the time until `/audio-input/<qube>` is `0`.

## Folds

`https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a1ef3c181004305d79c39e1744b6dc8d1d6796f2/proofs/QubesOS__qubes-gui-daemon__198-revision/README.md/traces.md` has one fold per run: `main`, the revision, `main` again, the qube's own agent, the older ring sizes, the must-keep list, build and lint.

## Thread state

Read anonymously at 21:46 UTC on 14 Dec 2026: open, head `be749abe`, no review, no review comment, one comment (fact 8). The issue QubesOS/qubes-issues#11368 has no comment.

## Models, for the `Models used` line

Finding: not recorded (the attribution record has no finding entry for this PR). Verification: Claude Opus 5.5 and Claude Fable 5.2 ran the lab runs of this revision in this lane; Claude Opus 5.5 made the first proof folder. Patch: Claude Opus 5.5 (refusal fallback while Claude Fable 5.2 was unavailable) and Claude Fable 5.2 (playback flag, comments, commit message). Review: council RESUBMIT-gui-daemon-198 (rounds and models in `push.md`). Text: the prose step.

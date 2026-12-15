# Responses to council round 1, RESUBMIT-ISSUES-qi-3-11368

Revision after this round: Claude Fable 5.2 (most edits, new title), Claude Opus 5.5 (refusal fallback for Fable in this turn: wording of Brief summary sentences 2 and 5, the 51 s sentence, steps 4 and 5, the build sentence in step 1, the model line, this file).

G = gpt-6.3-astra, N = gemini-4-neon, O = claude-opus-5-5; B = blocking, NB = non-blocking.

## Blocking

- G-B1, two reader modes hidden behind one sentence. Fixed. Brief summary sentence 2 now covers both modes ("slowly or not at all"), and the last summary sentence ties the delivered bytes to "one of the three runs with a slow reader". Actual behavior splits the six runs into three slow-reader runs and three runs that read nothing for 14 s.
- G-B2, steps were an outline of a script that needs lab helpers. Fixed. Above the steps: the script "uses helper functions that the test record doesn't include, so the steps give its commands". The steps now list those commands in the order the script runs them (t198d.sh lines 19-31): create the qube with dom0 as its audio qube, stop the audio agent and start the test program, restart the dom0 audio daemon as the desktop user, start the QubesDB read loop, then attach, wait 0.5 s, play, detach, wait 2 s, play.
- G-B3, "handled the detach within 2 to 30 ms". Fixed: "With it the entry was `0` within 2 to 30 ms in four runs, read every 20 ms, and none of them delivered the second pattern."
- G-B4, the source permalink revision. Fixed: the link text says "code at v4.3.20". 0542143e is the v4.3.20 tag and the release4.3 head (O checked this too). The range is now L396-L405, the whole write loop.
- N-B1, a fixed 8 s window. Fixed. Brief summary: dom0 "keeps recording for as long as it does", and the 7.6 to 8.0 s figure is now "until the program read fast again". Additional information adds the earlier run with a reader that stayed slow: "the entry was still `1` when that run ended, 51 s after the detach" (trace 57: detach at 06:04:50, case result at 06:05:41 with transition_ms=None).
- N-B2, the six runs pooled. Fixed (see G-B1).
- N-B3, steps not runnable. Fixed (see G-B2). Step 1 creates the qube and builds the test program; step 4 gives the QubesDB read loop as the script ran it; step 5 has the 0.5 s pause. Additional information says that the player writes to the default sink and that the daemon records the monitor of that sink, on a machine without a microphone.
- N-B4, grounds and how common the precondition is. Fixed: "No qube has the microphone by default, so this needs a qube that the user attached it to." The effect is now sentence 1; the test narration is one sentence on the tested setup plus two result sentences.

## Non-blocking

- G-NB1, effect first in sentence 1. Fixed: "A compromised qube can get audio that dom0 records after the user detaches its microphone."
- G-NB2, repeated precondition. Fixed: one sentence, now with the default ("No qube has the microphone by default...").
- G-NB3, test-program wording. Fixed: "a test program in place of the audio agent in the qube".
- G-NB4, "5 s of the second pattern". Fixed: "881,852 bytes of the second pattern, almost all 5 s of it".
- G-NB5, the buffering guess and the repeated result. Fixed: the PipeWire guess is gone; the earlier runs are one short paragraph with the trace link.
- G-NB6, tested configuration. Fixed: "I tested PipeWire in dom0 on a machine without a microphone."
- G-NB7, fold introduction. Fixed: one sentence names the run and the substitution and links the raw log; two short sentences explain the script label and the daemon's last line.
- G-NB8, scope. Kept: six headings, release and package, one problem, cause and fix link; the PR keeps the protocol and design details.
- G-NB9, title. Fixed: Claude Fable 5.2 wrote a new title, "A qube can get audio recorded after its microphone is detached [sec:high]", without the component prefix and the port number. The tag is unchanged; whether it should be `:mid` is a question for the priority judge (see O-NB1), listed in SUMMARY.md.
- G-NB10, model line. Fixed: "finding by a model not recorded", and the review entry names this council's critics. The S6 WARN on the one-line disclosure stays and is recorded in the lane note.
- N-NB1, repetition across sections. Fixed: the run counts are in Brief summary once and in Actual behavior once; Additional information no longer repeats them.
- N-NB2, D0 points in the old sentences. Fixed by the rewrite: short subject in sentence 1, no "The detach returns..." chain, no bare "This", no "of ... of" chain, "The delay showed" is gone, the fold introduction is shorter and quotes the script label exactly.
- N-NB3, limitation sentences. Fixed: one sentence on the tested setup, one on how the player reaches the recorded source.
- N-NB4, permalink range, substitution order, raw-log link. Fixed: L396-L405; `mic-qube` is declared before the Actual block; the fold sentence links the raw log (trace-3-stock-leak.txt at 7f99c9e).
- N-NB5, the 8 s premise in the title note. Fixed: the new title states no duration.
- O-NB1, title by Gemini, prefix, `[sec:high]` against `P: default`. Title rewritten by Fable (see G-NB9). The tag stays `[sec:high]`: this lane has no priority verdict for #11368 (SEC-KIND-XFAM final has no entry for it), and the priority judge sets the tag. The lane SUMMARY.md lists it for that judge, with O's reasons (opt-in attach, maintainers' `P: default`).
- O-NB2, sentence 2 scope. Fixed (see G-B1).
- O-NB3, one name for the stream. Fixed: "recording stream" in Brief summary and step 2.
- O-NB4, "of the qube". Fixed (see G-NB3).
- O-NB5, "the source that it records". Fixed: "The player writes to the default sink, and the daemon records the monitor of that sink."
- O-NB6, restart as a step. Fixed: step 3, "In dom0, as the desktop user, restart the audio daemon for the qube", with the two commands; step 2 has the unit list.
- O-NB7, colon join in the fold paragraph. Fixed: "The script prints 'stalled reader' for both reader modes. This run used the slow reader."; `mic-qube` is declared before the Actual block.
- O-NB8, the `libvchan_client_init_async_finish` line. Fixed: "The last line, from the daemon, appears in every run, also with the fix."
- O-NB9, why the stuck write matters. Fixed: "The detach only changes a QubesDB entry that `pacat-simple-vchan`, the dom0 audio daemon, watches. ... While the qube doesn't read, the daemon is stuck in that write and doesn't see the change." The `-n` remark is left out: it is about how the daemon is started, which the PR explains.
- O-NB10, default setup in the precondition. Fixed: "I tested this with audio in dom0".
- O-NB11, `main`. Left out on purpose: `affects-4.3` covers the release, and the PR says which branches it targets.
- O-NB12, model line. Fixed (see G-NB10).
- O-NB13, D0 detectors without spaCy. Checked: on this host style-check runs the D0 detectors (its output lists D0 findings such as S6, W7, S2); the only WARN left is S6 on the model line.
- O-NB14, fact checks. No change needed.

## Choice

All three critics chose option A of PLAN.md. A is kept.

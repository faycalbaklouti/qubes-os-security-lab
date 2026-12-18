# Plan: capture kit fixes after the verifier's review

Problem: the kit a user runs in a frozen Whonix disposable leaked private strings in frame names (its URL filter was a denylist), could leave the raw profile behind, parsed a profile that might be incomplete, printed "written:" after failures, aborted when a thread exited, could signal a wrong process, and showed only cumulative CPU times. The verifier listed eight fixes (CONTEXT.md).

## Options

Frame names:
A. Keep the denylist and add the leak classes the verifier found. Fails open on the next unknown form.
B. Allow-list: native addresses as library offsets; static C++ labels (identifiers, optionally qualified with ::); "(root)"; JavaScript frames whose file is chrome://, resource:// (query and fragment cut), self-hosted or [System Principal], with a plain function name (identifier characters, optional get/set/bound prefix). Everything else becomes <redacted>. Labels with a dynamic part (a space after the label) are redacted too, which loses some context but no stack depth.
C. Drop every non-native frame. Safest, but loses the JavaScript location, which was the decisive line in the synthetic spin.

Raw profile cleanup:
A. trap rm on EXIT, INT, TERM only.
B. Same, plus: after SIGUSR2, delete every copy that appears within 20 s, because a responsive Gecko writes the file a second time from its main thread (platform.cpp profiler_dump_and_stop). The trap ignores further signals while it does that.

Completeness: accept the profile when it parses as JSON and its size and mtime were unchanged for 1 s; give up after 60 s. Report: build it in a temporary folder and move it to ~/tb-freeze-report.txt only on success, so a failed run leaves an earlier report alone.

## Choice

B for frame names (the verifier's own wording: keep chrome://, resource://, [System Principal], self-hosted and static label identifiers) and B for cleanup (the second write is in Gecko's code, and the healthy-browser case is the common one). moz-src:/// files stay redacted because the verifier's list doesn't include them.

# Judgement: QubesOS/qubes-linux-utils, new PR for QubesOS/qubes-issues#10936 (queue item IF2-10936-new-pr)

Judge: separate judge lane JQ-IF2 (did not write the PR). Date: 2026-12-13.

Gate 1 (issue): open, user-reported (unman), labels C: core, P: default, needs diagnosis, affects-4.3; no assignee, no
comments, timeline has no PR or commit except our tracker commit b8394ac4. qrexec-lib/unpack.c unchanged on main and
release4.3 since 712c5de3 (2024-06-28); main head is still 3272160c (the PR base).

Gate 2 (maintainer view): one line in process_one_file_link(): do_exit(-rc, untrusted_content) -> do_exit(-rc,
untrusted_name). Every other do_exit in that function already sends untrusted_name, and pack.c's ENOLINK branch (with
its FIXME) prints the returned string as the link's location, so this is the receiver matching the sender. Security side,
judged carefully because unpack.c parses data from another qube: no change to what is accepted or refused, no memory
change (both buffers NUL-terminated and bounded by MAX_PATH_LENGTH), and both strings come from the sender; the sender
already sanitizes the returned name (sanitize_remote_filename) and a malicious receiver could always return any name.
So no security impact; framed as an error-message fix. Only test harness in qrexec-lib is validator-test.c (pure.c); a
unit test for this line would need a new harness, which is more than a one-line fix warrants. Open PRs #148 and #150
(hippalectryon-0) touch unpack.c: 3-way merge with ours is clean for both (same preimage d4ec1924). Pacing: one open PR of
ours in this repo (#156, labelled Low priority); adding a one-line fix for a user report is reasonable. Decision: send.

Gate 3 (proof): dom0 qvm-copy-to-vm before (official 4.3.19 and stock 4.3.20 build) and after (patched build in the
receiver's root with only qubes-utils changed, then in the template), dom0 dialog screenshots checked by eye, regression
copies (VM to VM, dom0 to VM with a relative symlink), make -C qrexec-lib check. Untested: Debian receiver (stated).

Priority: [bug:low]. The copy is refused correctly in every version; only the file named in the error changes. "Fixes"
kept: the issue is titled "fails with incorrect error"; the body says plainly that refusing the absolute link is intended,
so maintainers can judge whether the issue closes.

Backport: unpack.c is identical on release4.3; commit cherry-picks cleanly; no release4.3 PR.

Body changes: the lead now says the printed path is the target of the refused absolute symlink and that the refusal itself
is intended (the planned "shortcut" wording was a guess); added that every other error path already sends the link's path
and that both strings come from the sender, which sanitizes the name (the honest security framing); the After fold now
shows the receiver-root run where only qubes-utils changed (the planned template run also changed qubes-core-agent, which
muddied the A/B), with the template run kept as a sentence; added a sentence explaining the locally built qubes-core-agent
in the regression trace; clarified the regression fold title.
Title kept: qrexec-lib: name the refused symlink, not its target [bug:low]

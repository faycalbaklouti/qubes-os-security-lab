# IF2-10936-new-pr: done

Posted: https://github.com/QubesOS/qubes-linux-utils/pull/157 (2026-12-13 00:52 UTC), ready for review, base main.
Title: qrexec-lib: name the refused symlink, not its target [bug:low]
Branch: faycalbaklouti:fix-unpack-refused-symlink-name (topic branch of the fork; the fork's main was not touched).
Signed commit: 3f04e1ca55a1b7601b3bede7eb7d60cdc1843357, signed with C639016166787AC6. Its tree cd173011 equals the tree of
the lane's c90625c5; message and author (faycalbaklouti noreply) unchanged.
Checks after posting (re-fetched through the API): GitHub verification valid; policy/qubesos/code-signing success
("Signed with C639016166787AC6"); policy/qubesos/maintainer-tag pending (normal); continuous-integration/pullrequest
pending (pipeline running). Body ends with "Fixes QubesOS/qubes-issues#10936" and "Written with AI assistance.";
rendered HTML has the three-row table and three folds.

Gates: (1) #10936 open, user-reported (unman), no assignee, no comments, no PR or commit in the timeline except our tracker
commit; (2) maintainer view passed: one line, every other do_exit in process_one_file_link() already sends untrusted_name,
and pack.c's ENOLINK message (with its FIXME) expects the link's name; clean 3-way merges with open PRs #148 and #150
(same file); one other open PR of ours in this repo (#156, Low priority); (3) end-to-end proof complete (dom0
qvm-copy-to-vm before/after, dom0 dialog screenshots checked by eye, regressions, make -C qrexec-lib check); (4) Matrix
inbox read right before posting: no message from an invisiblethingslab.com account after 2026-12-13 00:25 UTC.

Security side (unpack.c parses data from another qube): no security impact. The change doesn't alter what the receiver
accepts or refuses and has no memory effect (both buffers are NUL-terminated and bounded). Both strings come from the
sender, the sender already sanitizes the returned name (sanitize_remote_filename), and a malicious receiver could
always return any name. The body says this in one sentence.

Priority: [bug:low]. The copy is refused correctly in every version; only the file named in the error changes.
"Fixes" kept: the issue is titled "fails with incorrect error", and the body says plainly that refusing the absolute link
is intended, so maintainers can decide whether the issue closes.

Body changes: the lead now says the printed path is the target of the refused absolute symlink and that refusing it is
intended (the planned "shortcut" wording was a guess); added the security framing above; the After fold now shows the run
in the receiver's root where only qubes-utils changed (the planned template run also changed qubes-core-agent, which
blurred the before/after comparison), and the template run is kept as a sentence; added a sentence explaining the locally
built qubes-core-agent in the regression trace; clarified the regression fold title.

Backport: unpack.c is identical on release4.3 and the commit cherry-picks cleanly, so no release4.3 PR.

Judgement notes: /srv/qubes-lab/runs/completion-20261212/JQ-IF2/judgements/QubesOS__qubes-linux-utils__new-10936.md
Posted body: /srv/qubes-lab/runs/completion-20261212/JQ-IF2/bodies/body-10936.md

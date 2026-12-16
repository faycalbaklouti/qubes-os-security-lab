# RESUBMIT-V3-gui-daemon-3 lane notes

Model: this session runs on Claude Opus 5.5 (anthropic/claude-opus-5-5; family.note: Fable unavailable at start). Every patch, record and council --author in this lane names Claude Opus 5.5.

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication (description and council read in full, clear-human-communication via the description skill) 2026-12-16T06:51:40Z
guide read: qubes-gui-daemon 2026-12-16T06:51:40Z

## State read 2026-12-16T06:51:40Z
- upstream main 4d8c2519ec7037d4cf7199404505418d343e401d (5 Dec 2026), unchanged.
- #197 head aa2cd1409908dd4fc2906e67ff3aab35441396ef, base main, branch vchan-read-events-full-ring, 1 commit, no comment, no review (GitHub snapshot 2026-12-16T06:16:18Z).
- #199 head 5d74d55e743fe842b1b93adeb00b59825e56675d, base main, branch fix/shmoverride-optional-privcmd-9717, 1 commit, no comment, no review (same snapshot).
- Nobody asked for a change on either PR: no reply.txt, no reply_file.
- Duplicate check: docs/submissions.md lists both as ours; JUDGE-QUEUE items/claimed/done/held/prejudge/verdicts hold no item for #197 or #199 (grep for 197/199, w2a-197, w2b-199).
- Earlier reworks: RESUBMIT-CODE-gui-daemon-w2a (#197, decided withdraw, nothing queued) and RESUBMIT-CODE-gui-daemon-w2b (#199, one-file revision, nothing queued). Neither lane has a transcript on aws2 (/srv/lanes/RESUBMIT-CODE-gui-daemon-w2a and -w2b don't exist; their notes name a 32-CPU host with /dev/kvm, i.e. lanes4), so their code counts as unverified and is written again here.
- Code on the PRs: Claude Opus 5.5 for both (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB transcript matches: #197 session ses_dabe71675ffepHId8W2fymFh4e, #199 session ses_d9bde008affensCqD4iPDaDY5I).
- aws3 and aws4: ssh connect timed out at 2026-12-16T06:51:40Z; builds run in podman on aws2 (small builds).

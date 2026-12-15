# Duplicate and channel check for the qubes-bsd-guests base-errata report, 15 Dec 2026 10:37 UTC

Repeated right before the drop 2 rewrite, as the lane brief asks. Anonymous GitHub API (core 52, search 10 left) and web pages.

| Where | Result |
|---|---|
| `repo:Nio692001/qubes-bsd-guests` issues and PRs (search API) | 0 |
| `author:faycalbaklouti qubes-bsd-guests` (search API) | 0 |
| `GET /repos/Nio692001/qubes-bsd-guests/security-advisories` | `[]` |
| `GET /repos/Nio692001/qubes-bsd-guests/private-vulnerability-reporting` | `{"enabled": false}` |
| Security tab, logged out | no "Report a vulnerability" button |
| Heads (`git ls-remote`) | `main` and tag `openbsd-drop2` at `7824c4da4eaa4ec72137f46003bce1b0fcde88e0`; tags `openbsd-drop1` and `openbsd-drop2` only |
| `SECURITY.md` at `7824c4d` | unchanged: "Please report security problems privately: use GitHub's "Report a vulnerability" button on this repository (Security tab). Don't open a public issue." |
| Forum thread 44607 | 21 posts, last 02:27 UTC; no post about syspatch, errata or the update check (keyword hits only in the announcement posts 1 and 2, about the planned security review) |
| `tracker/docs/submissions.md` (07:25 UTC copy) | no entry for this repository |
| JUDGE-QUEUE items, claimed, done, held | only `EXP-U54-BSD-GUESTS-base-errata` (held for this lane's text); `QUBSD-14-*` target BawdyAnarchist/quBSD, another project |

Result: no duplicate. The report goes in as one text for drop 1 and drop 2. Channel: the private "Report a vulnerability" form, which SECURITY.md asks for; while the form is off, only the contact request is posted (POSTING.md item 9).

## Recheck, 15 Dec 2026 13:25 UTC

Anonymous REST and search API (search 10 of 10 left, core 28 of 60 before the calls), `git ls-remote`, the forum JSON and the lab copies.

| Repository | Issues and PRs updated since 11:00 UTC | By faycalbaklouti | Head |
|---|---|---|---|
| alex-schose/qubes-mcp | 0 | 0 | `9bf3b7df5118df678fe6c02333120580f17542f5` |
| slchris/qubes-air | 0 | 0 | `0fc61e9ad4730206cdd8d3601bdfb81443b935a3` |
| slchris/qubes-salt-config | 0 | 0 | `44d565d5295138f0c51b6024f56246aa4b583afd` |
| Nio692001/qubes-bsd-guests | 0; advisories `[]`; private reporting `{"enabled": false}` | 0 | `7824c4da4eaa4ec72137f46003bce1b0fcde88e0`, tags `openbsd-drop1` and `openbsd-drop2` only |

Forum thread 44607: 21 posts, last at 02:27 UTC, nothing new. `tracker/docs/submissions.md` (copy of 12:52 UTC): no entry for the four repositories. JUDGE-QUEUE: the six items are in `items/` with their `held/` notes; nothing in `claimed/` or `done/`. Result: no duplicate.

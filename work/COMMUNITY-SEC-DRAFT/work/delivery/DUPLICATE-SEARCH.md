# Duplicate and channel search for the six reports

Done 14 Dec 2026 at 14:17 UTC with the anonymous GitHub REST API and the GitHub web pages (raw answers in `duplicate-search/`), repeated in part at about 19:30 UTC. The API was rate-limited after 19:20 UTC, so the judge repeats the issue and advisory search before posting.

## Our own earlier submissions

- `tracker/docs/submissions.md` (refreshed 14 Dec 2026, 17:48 UTC): no entry for alex-schose, slchris or Nio692001.
- `JUDGE-QUEUE`: the six items of the finder and verifier lanes are in `items/` and held in `held/` since 16:01 UTC, with the reason "Superseded by the Fable-written texts of writer lane COMMUNITY-SEC-DRAFT". No item for these projects is in `claimed/` or `done/`.
- GitHub search `involves:alex-schose`, `involves:slchris` and `involves:Nio692001` for our account: 0 results each.

## alex-schose/qubes-mcp

- Head: `9bf3b7d`, unchanged at 19:30 UTC.
- Issues and PRs, all states: one closed docs PR by the owner (#1). No advisories. 0 discussions.
- Private vulnerability reporting: off. No SECURITY.md. `OPEN_QUESTIONS.md` lines 8-10 name a GitHub issue as a place for review. Channel: three public issues.
- Related, not a duplicate: our QubesOS/qubes-issues#11324 (closed as not planned) and our open PR QubesOS/qubes-desktop-linux-common#84 cover the Qubes side of the menu path. The menu-items report links #84.

## slchris/qubes-salt-config

- Head: tested `08470ce`. At 19:30 UTC the head was `44d565d` (PR #93, a CLI pin bump); `git diff` shows no change to `salt/mgmt/remotevm/`, `salt/config.jinja`, `docs/qubesair-desktop.md` or `tests/`.
- Issues: none; 92 PRs, none about the gRPC policy. Code search for `GrpcProxy`: only the owner's merged PR #3. No advisories.
- Private vulnerability reporting: off. No SECURITY.md. Channel: public issue.

## slchris/qubes-air

- Head: `0fc61e9` (v0.2.3), unchanged at 19:30 UTC.
- 100 newest issues and PRs read; searches for `SSHProxy` and for a policy bypass: 0 results; `GrpcProxy`: only the owner's merged PR #90. No advisories.
- Private vulnerability reporting: off. No SECURITY.md. Channel: public issue, after the salt-config report.

## Nio692001/qubes-bsd-guests

- Head: `2394eb6`, unchanged at 19:30 UTC; it is also the `openbsd-drop1` tag.
- Issues, PRs, advisories: none. Forum thread 44607: 10 posts, no bug report.
- `SECURITY.md` asks for private reports through the "Report a vulnerability" button. Private vulnerability reporting was off at 14:17 UTC (`enabled: false`), and the Security pages showed no button. Blank issues are off; the issue chooser links the advisory form for security problems.
- Channel: the private advisory form if it is on when the judge posts. Otherwise only the contact request in `contact-request.md`, which carries no finding.

## Recheck at 20:14 UTC

Anonymous REST calls, 14 Dec 2026, about 20:14 UTC:

- Heads unchanged: qubes-mcp `9bf3b7d`, qubes-salt-config `44d565d`, qubes-air `0fc61e9`, qubes-bsd-guests `2394eb6`.
- Newest issues and PRs: qubes-mcp still only #1; qubes-salt-config #91-#93 are bot pin bumps; qubes-air #120-#122 are a CI issue by the owner and dependabot PRs; qubes-bsd-guests has none. None covers a finding of these reports.
- qubes-bsd-guests private vulnerability reporting: `{"enabled": false}`, so the contact request is the channel unless the maintainer switches the form on before the judge posts.

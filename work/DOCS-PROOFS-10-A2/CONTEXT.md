# Context for the council: DOCS-PROOFS-10-A2

`docs.patch` rewrites 26 proof pages (README.md files under `proofs/`) of the public audit tracker
github.com/faycalbaklouti/qubes-os-security-lab. Upstream issues, pull requests and mails link these pages, often at
a fixed commit, so a reader arrives to check one claim. The pages are records of tests, not change descriptions.

What must stay, byte for byte or as a fact:

- Every fenced code block and every pipeline table between `<!-- models: ... -->` and `<!-- /models: ... -->`
  (checked by script: all 26 pages identical to the base in those blocks). Only missing fence languages were added.
- Every number, version, hash, date, verdict and file reference of the base pages (checked by script).
- The heading `## Correction to our RFC v2 2/4` (other pages link its anchor).
- The last two lines of each page: the `Models used:` line and `Written with AI assistance.`

Status facts added on 18 Dec 2026, with their sources:

| Page | Fact | Source |
|---|---|---|
| onion-grater 16 | PR open, branch now one commit, description links 16-r2 | GitHub snapshot 18 Dec 03:36 UTC (head b9de1e5e, 1 commit), proofs/Whonix__onion-grater__16-r2 |
| qubes-whonix 11 | PR open, description links 11-v3 | snapshot, proofs/Whonix__qubes-whonix__11-v3 |
| whonix-firewall 22 | PR open, three commits, description links 22-rework | snapshot, proofs/Whonix__whonix-firewall__22-rework |
| lockdown-transaction | patch sent as whonix-firewall#23 on 13 Dec, open, description links 23-one-transaction | JUDGE-QUEUE done/EXP-U15-ver-01-whonix-firewall-lockdown-pr.md, snapshot |
| advisory 20 | fix posted as qubes-core-qrexec#263 on 14 Dec, tagged [sec:mid], open | done/ADV20-REMOTEVM-10914-pr.md, docs/submissions.md, GitHub API 18 Dec |
| dispvm-fetch 2 | PR open, two commits, description links 2-r2 | snapshot, proofs/arkenoi__qubes-dispvm-fetch__2-r2 |
| win-idd-driver 11 | PR open, reworked 16 Dec, PR and issue link 11-r2 | snapshot |
| qports mail series | follow-up mail of 12 Dec 12:14 UTC with the results and 3/4 v2 | docs/audit-completion-and-submission-manifest-2026-12-11.md |
| qusal 147, 148 | #148 revised 16 Dec, record 148-v3 | snapshot, proofs/ben-grande__qusal__148-v3 |
| keepass | PR commit rewritten 16 Dec with the same tree, recheck record | proofs/codewhitesec__qubes-keepass__xfce-window-id-recheck |
| securedrop 2071 | deeplow requested changes 15 Dec, branch revised, micahflee approved 16 Dec | snapshot reviews |
| fwupd jcat | issue not filed (issue form is for people); fix sent as fwupd/fwupd#11617 on 17 Dec, open | held/EXP-U3-ver-fwupd-jcat-issue.md, snapshot |
| libvirt (two pages) | not sent upstream: non-security, and libvirt declines AI-generated contributions | held/EXP-U4-01-libvirt-rfc.md, held/EXP-U4-05-libvirt-rfcs.md |
| usbip four fixes | RFC 0/4 mailed 12 Dec; Greg Kroah-Hartman: "Again, no, please stop." on 13 Dec | lore link on the page, advisory 39 |
| vhci ISO v3 | results sent to linux-usb in a reply to v3 on 14 Dec | done/USBIP-YL-reply.md |
| xen-blk | RFC patches mailed 12 Dec | docs/uncovered-territories-coverage-2026-12-12.md |

Lab qube names (`e2e-*`) are replaced by roles in prose and kept inside commands, output and policy lines. Lab
vocabulary ("nested lab", "L0", "AWS") is gone from the prose. Tables lost their 64-character hashes (moved to
lists) and their widest columns.

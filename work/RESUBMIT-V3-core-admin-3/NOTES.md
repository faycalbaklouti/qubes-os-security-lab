# RESUBMIT-V3-core-admin-3 lane notes

Lane host: aws2 (qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Lane dir on the lab host: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-3/.
Model: anthropic/claude-opus-5-5 for every step of this lane (PI_MODEL of this session; family.note: the writer gate moved the lane from Fable 5.2 to Opus 5.5 at 2026-12-16T03:38:03Z because Fable access is constrained).

skills loaded: qubes-code-quality debe010d, qubes-description-quality 05feccfa, clear-human-communication bb48f5b4, qubes-submission-council cbac893b, qubes-maintainer-review 988273c9 2026-12-16T03:43:48Z
guide read: qubes-core-admin (references/repos/qubes-core-admin.md e20b9509, references/families/core-admin.md 657e667a) 2026-12-16T03:43:48Z
Also read before the first repository read: /srv/lanes/rules/{ISSUE-FIX-RULES,REVIEW-RULES,CLARITY-RULES,PROOF-RULES}.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md, RESUBMIT-ATTRIB/DEEP-ATTRIB.md and attribution.json (entries for #997, #999, #1006, #1014; #1042 is newer than the file), council.py, prose_writer.py and WRITER-CARD.md, and the sibling lane RESUBMIT-V3-core-admin (its NOTES.md, item and push.md for #1015, its ci-run.sh) as a format reference.

## State read

GitHub snapshot taken 2026-12-16T03:03:15Z (INDEX.json), fork heads read again with git ls-remote at 03:47Z.

| PR | head branch | head | parent | commits | person's review or comment after our last post |
|---|---|---|---|---|---|
| #999 | fix/firewall-expire-reload | 31f22512 | 54618967 | 1 | none: marmarek's review of 11 Dec 19:15Z (changes requested) and 19:37Z were answered on 11 Dec and again on 15 Dec 13:26Z, where we asked him a design question; nothing from him since (his 11 Dec 18:49Z comment is "PipelineRetry") |
| #1042 | fix/firewall-drop-on-disconnect | 167f7fd1 | fb2b66d8 | 1 | none (codecov bot only) |
| #997 | fix/security-hardening | 6a5c0d0a | see PR-997 | 1 | none (codecov bot only) |
| #1006 | qmemman-surplus-rate-limit | 8b194aea | see PR-1006 | 2 | ben-grande 10 Dec 18:46Z, answered by us 10 Dec 18:52Z; nothing since |
| #1014 | fix/dispvm-sync-audiovm-guivm-tags | 2e89e6fd | see PR-1014 | 1 | none (codecov bot only) |

Upstream main fb2b66d8, release4.3 d092db8b (git fetch at 03:47Z).

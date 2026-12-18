# Context for the critic: what this artifact is

`docs.patch` rewrites 26 proof READMEs of our own public audit tracker (faycalbaklouti/qubes-os-security-lab), against tracker `main` at `81a0ce8d`. These are documentation pages, not a PR body or an issue. Upstream issues, PRs and mails link to them, usually at a commit permalink, so the old text stays visible there; the rewrite serves readers who open the current pages. The owner of the tracker asked for better prose and a clearer rendered page.

Rules of the task:

- Lead with what was shown and where the raw logs are.
- Keep every fact: numbers, versions, dates, verdicts, commands, link targets. Verbatim trace and log blocks stay byte for byte inside (a script copied them from the base version).
- Don't rename, move or delete files, and keep anchors that other pages link to: `#both-prs-together-on-current-main`, `#what-was-built` and `#where-it-ran` on the 243-244 page, and `#must-keep-working-...`, `#what-was-built` and `#where-it-ran` on the dnshole 14 page (posted comments link them).
- Correct statements that are out of date, from the tracker's `docs/submissions.md`, the hourly GitHub snapshot and the notes of the posting queue.
- No lab host names, IP addresses of lab hosts, internal lane names or lab-wide qube names (`e2e-<lane>-*`) in the prose. Logs keep their names; pages say which name suffix is which role.
- The sections between `<!-- models: ... -->` and `<!-- /models: ... -->` are written by a pipeline from queue records and must stay byte for byte. They contain model names and internal record names; the checker's FAILs inside them are exempt.

The shape follows the pages that other lanes applied on `main` today: a title that names the record (and says "first head" or "split revision of 12 Dec" where the PR moved on), a lead with what was shown, a status paragraph with the current upstream state and a link to the newer record, then results, how it ran, versions, what was not covered, a `Models used:` line and `Written with AI assistance.`

Facts that changed since these pages were written, now on the pages:

1. mirage/mirage-qubes#84 was cut down to four commits on 13 Dec and revised again on 16 Dec (head `9675fafc`); its description links `84-rework`. Source: snapshot, queue done note MV2-mirage-qubes-84.
2. reynir/qubes-mirage-ssh-agent#20 got the simplified branch on 13 Dec and was rebased on 16 Dec to the prefix check alone (head `55c6b132`); its description links `20-v3`. Source: snapshot, done note MV2-mirage-ssh-agent-20, the `20-v3` record.
3. robur-coop/qubes-miragevpn#25 was revised on 16 Dec to one commit with the same tree as the tested `f9fcab55`. Source: the `25-rework` record.
4. nil0x42/qubes-screenshooter#4 was revised on 16 Dec (head `82c2a4b4`); its description links `unstripped-send-v3`.
5. palainp/qubes-mirage-dnshole#13 was closed unmerged on 13 Dec in favour of palainp's #14, merged on 15 Dec; #12 closed. Source: done note MV2-T-mirage-dnshole-13-close, API.
6. mirage/qubes-mirage-firewall#242 was closed unmerged on 13 Dec in favour of palainp's #243 and #244 (both open); #241 was merged on 13 Dec with the tested head `48746c8`. Source: done note MV2-T-mirage-firewall-242-close, API, submissions.md.
7. mirage/shared-memory-ring#46 was closed on 16 Dec in favour of palainp's #47, merged the same day, which closed #45. Source: done note RESUBMIT-V3-mirage-shared-memory-ring-close-46, API.
8. linuxboot/heads#2280: maintainer tlaurion opened draft PR #2295 on 15 Dec. Source: API, the issue body.
9. The xen-pt page was filed as QubesOS/qubes-issues#11403 (open), which links it. Source: done note T6-live-stubdom-xen-pt-patch0005.
10. The Linux patches were mailed on 12 Dec (gntalloc and x86/xen at 16:02 UTC; privcmd mremap, privcmd mmap_resource v2, netback and netfront 21:05-21:13 UTC). The mmap_resource patch on the earlier privcmd page is v1, which was replaced by v2 before mailing. Source: ACTIONS.md, done notes GX-*.
11. The gntalloc/x86 page named a whole-console log, `logs/console-all-e2e-gx-pv.log`, that was never published (no git history; the proof-repair lane of 17 Dec found it absent). The page now says so.
12. The #242 page said the unresolved-drop choice "is asked in #239". That question was never posted (held note MV2-mirage-firewall-242), and #239 now says #244 fixes points 1 and 2. The page now says so.

Checks run on the 26 pages:

- A guard script compares each page with its version on `main`: every fenced block, models section, number, hash, code span and URL of the old page must still be on the new one, and every relative link must resolve. The only fences that differ are two hand-written sketches with lab qube names (the ssh-agent policy line and the miragevpn topology line), now said in words with role names. The code spans that are gone are lab qube names.
- `render_md.py --check`: 0 errors on all 26.
- `style-check --kind issue` (with `--sec` on the three pages whose item is `sec`: heads 2280, firewall 242-mv2 and 243-244): 0 FAIL outside the protected sections, except the test address `<public-ip>` on the three dnshole pages. That address is test data (what the test net qube answered for `example.com`), not a lab address.

Choices a critic may want to challenge:

- The `Models used:` line names "page text by Claude Opus 5.5" (the model this lane ran on) and the test model from the session records.
- Three file-list pages (heads issue-2280, the OCaml harness, rust-vmm 221) now say what each log shows; the descriptions come from the log lines themselves.

Round 1 (GPT 6.3 Astra, cut and reader) was clean. Of its 31 cuts, 25 were applied as written, 4 with a small change (possessives on identifiers, a semicolon) and 2 were rejected: "This head is no longer the PR." (the status a reader from an old permalink needs first) and "That's why passthrough qubes work today." (the reason behind the low-impact rating). The reader's three questions led to corrections that are new author wording in this round:

- mirage-net-xen: run A (stock) stopped during T4, so the T5 and T6 values shown under stock were run B's (with shared-memory-ring#46). The stock column now says "not reached", and a sentence gives run B's results.
- firewall 243-244: the #244 row now says the drop applies "when DNS doesn't answer", and the NXDOMAIN/NODATA row says "ignored as no match".
- "current main" on the 243-244 and dnshole 14 pages now says main at the time of the test, because both repositories moved since (GitHub API, 18 Dec).

Round 2 (GPT 6.3 Astra) was clean as well. Of its 24 cuts, 23 were applied and 1 rejected (the merge-conflict note in the 243-244 section that posted comments link). Its reader's three questions led to new wording in this round: the 243-244 section says that "current main" in its heading (kept for the anchor) is main on 13 December, `80bdb884`; the privcmd v2 table splits the plain hypercall (returns Xen 4.19) from the requests that return `ESRCH`; the dnshole 13 lead says "a blocklist bypass and the missing check on client source addresses" instead of "two blocklist bypasses", because the spoofed-source test shows only that the packets were processed.

Please judge the pages as documentation of the tracker: is the first screen clear, are the facts and limits stated at their evidence tier, is anything misleading, stale or internal.

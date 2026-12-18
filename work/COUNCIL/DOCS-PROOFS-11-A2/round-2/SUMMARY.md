# Council DOCS-PROOFS-11-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 24 cuts applied, 0 not found | - | - | 80 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 62 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-11-A2/round-2/cut-docs.patch` (24 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The unpatched and the patched kernel were built from the same sources and config" WITH "Both kernels were built from the same sources and config"
- DELETE "The unpatched kernel is torvalds/linux `c7e6e95444f8`."
- REPLACE "Review found that this was wrong:" WITH "This was wrong:"
- REPLACE "The results on this page cover the two patches in `patches/`, not #2295." WITH "These tests cover the two patches in `patches/`, not #2295."
- REPLACE "The first fold gives each scenario's commands, markers, messages and exit codes." WITH "The first fold lists commands and messages for each scenario."
- REPLACE "Two separate upstream issues share this folder. Both were shown with test harnesses that compile the real upstream source." WITH "Test harnesses compiled the real upstream source and reproduced both issues."
- DELETE "Over real Xen vchan, `main` against this branch."
- REPLACE "Both builds behave the same. QubesDB firewall rules sync," WITH "On both builds, QubesDB firewall rules sync,"
- REPLACE "Each one uses the next as its net qube, and their names in the logs end in the suffix given:" WITH "Each uses the next as its net qube. Log name suffixes are in parentheses:"
- DELETE "The `main` build reproduces the committed hash."
- REPLACE "The question on point 3 is answered from the code plus a harness run against the real mirage-nat (not live)." WITH "The answer to point 3 comes from source inspection and a harness using real mirage-nat, not a live test."
- DELETE "Only `qubes-firewall.sha256` conflicts. Main's file was kept, so its hash doesn't apply."
- DELETE "- dom0 package freshness against latest + security-testing was not re-checked."
- REPLACE "Their names in the logs end in the suffix given in parentheses." WITH "Log name suffixes are in parentheses."
- REPLACE "Two later records exist: the" WITH "Later records: the"
- REPLACE "PR #13 closes two blocklist bypasses in qubes-mirage-dnshole without breaking normal use." WITH "PR #13 closes two blocklist bypasses."
- REPLACE "The probes behind each row, in the same order:" WITH "Probes in table order:"
- DELETE "The `master` build gives the same hash as that record."
- REPLACE "The replies the client got with the PR head have the sha256" WITH "With the PR head, the client received replies with SHA-256 hashes"
- REPLACE "These are the mocked-ioctl runs that [rust-vmm/rust-vmm#221](https://github.com/rust-vmm/rust-vmm/issues/221) links." WITH "[rust-vmm/rust-vmm#221](https://github.com/rust-vmm/rust-vmm/issues/221) links these runs."
- DELETE "The commands and timings:"
- DELETE "The claim stays unproven, and `full-tcb/17` stays unsent."
- REPLACE "The qube's own view of its own device only." WITH "Only the qube's view of its device is affected."
- DELETE "A note for others:"

### Reader

1. This revises 26 test records for Qubes OS and related projects. The pages describe what failed, which revisions were tested, what happened after applying the fixes, and where to find the original evidence. They also distinguish earlier patches from the versions maintainers subsequently chose.

2. The records cover separate problems affecting different users. For example, Mirage firewall users can have traffic pass despite a deny rule, screenshot users can inadvertently send identifying information, and users who fail to unlock an encrypted device can leave two disposables running. What was wrong with the documentation itself is not stated.

3. The change reorganizes the proof READMEs around results, normal-use checks, test environments and limitations. It adds links to subsequent revisions, records upstream decisions and identifies which conclusions came from live tests, emulation, harnesses or source inspection.

4. The reason is clearest where a patch changed after testing. For example, the current SSH agent PR dropped the message length limit tested in an earlier revision. Keeping the original results alongside a link to the newer test prevents readers from attributing that protection to the current PR.

5. Before merging, I'd check three things:
   - The firewall #243/#244 page says “Both PRs together on current main” but immediately explains that `main` has moved on. Which revision should readers understand as the tested baseline?
   - The privcmd v2 table groups the plain hypercall with requests returning `ESRCH`, but the following paragraph says the hypercall returned Xen 4.19. I'd check the log and separate those results.
   - The #13 dnshole page calls both findings blocklist bypasses. The spoofed-source test shows that the packet was processed, but does it establish that a client received a blocked answer?

6. I would have skipped these sentences on a first pass, particularly where the same information appeared on several pages:

   - “The raw logs are listed [below](#raw-material).”
   - “The x86/xen one went to the x86 maintainers too.”
   - “It's kept for completeness and isn't part of the result above.”
   - “The logs are copied unchanged from the working directory of the test run, except that lab host names, addresses and instance IDs would be replaced.”
   - “Paths under `/srv/` in them are the lab's scratch directories.”
   - “The file is copied unchanged from the working directory of the test run, except that lab host names, addresses and instance IDs would be replaced.”
   - “Paths under `/srv/` in it are the lab's scratch directories.”
   - “The scripts are the same as in the earlier #84 record, with renamed qubes.”
   - “The scripts are the same as in the earlier #13 record, with renamed qubes.”
   - “The `main` builds reproduce the hashes of the earlier #84 record.”
   - “The `master` build gives the same hash as that record.”
   - “Log name suffixes are in parentheses.”
   - “Nothing here depends on it.”
   - “There are no mouse clicks in this run.”
   - “Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no collapsed section titled “Testing and verification” in the supplied text. The pages already present the test results directly. I would open the privcmd v2 trace to resolve the discrepancy in the table and the Heads screenshots to compare the two firmware builds.

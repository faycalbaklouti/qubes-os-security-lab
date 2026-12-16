# FINDINGS-EXP-U36-A2 notes

Lane FINDINGS-EXP-U36-A2 continues FINDINGS-EXP-U36 (stranded on lanes4). FINDINGS-EXP-U36 left only its STATUS on aws (no PLAN, notes, patch or queue items), so this lane starts from the audit sources.

Writer model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5; the writer gate found Fable 5.2 unavailable at 2026-12-16T11:42:21Z).

skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality, qubes-submission-council (plus lane rules PROOF-RULES, CLARITY-RULES, EXP-RULES, tools/README) 2026-12-16T11:44:45Z

## Decisions

- Finding 1 (Whonix/Kicksecure tags) was posted as qubes-issues#11418 and qubes-core-admin#1041 on 15 Dec as [sec:low] and retitled [bug:low] at 23:19Z after ben-grande's review (JUDGE-QUEUE done/REV-1041-BEN-*; snapshot 11:37Z 16 Dec). Our own issue body now says it isn't a security issue. So EXP-U36 has no security finding: no advisory page, no queue item. Finding 1 reuses proofs/QubesOS__qubes-core-admin__deferred-template-tags/ unchanged.
- Findings 2-6 are tracker-only (non-security; no user report found; marmarek msg06016). New proof folders, one per finding, plus a lab-record folder for versions and the deferred-template checks.
- No test scripts published: the writer note forbids opening PoC code (run/ = finding-NN/poc/). Logs print every command with return codes.
- Not published (internal): notes-append files, 00-lab-identity.md, run-record.txt, GitHub search dumps, f01 logs of the verifier (superseded by the fix lane's three-arm proof).

## Substitution map (internal; READMEs only say that names and paths were shortened)

EXP-U36-01B -> finding-01b; EXP-U36-03B -> finding-03b; EXP-U36-0N -> finding-0N; /root/completion-20261212/EXP-U36/ -> /root/test/; /srv/lanes/EXP-U36/asan/vm-log-asan -> ./vm-log-asan; u36pol.py -> policy-eval.py; " ON u36v " -> " ON THE LAB DOM0 "; 30-u36v-log2.policy -> 30-test-log2.policy; u36- -> test-; "in u36" -> "in the lab"; aws4_ -> host_; "EXP-U23 " and "EXP-U7 " removed; EXP-U7-02 -> qubes-issues#11372. File renames: log_u36v_probe.txt -> lab-probe.txt, log_qrexec_exc_and_sha1s.txt -> source-hashes.txt. Counts per file: scrub.py output in this lane's transcript. Leak scan (leakscan.py): 36 files, only hits are the prescribed audit page name.

## Corrections to the finder found while writing (not on the pages as errors, just not claimed)

- d5 section 1: the cache-on-create step reused an existing qube (qvm-create rc=1 "Qube already exists"), so only removal was tested.
- d5b: "volume.CloneTo private while running (refused on main)" failed on a missing payload (ProtocolError), so it doesn't show the refusal; "Set maxmem on running non-hotplug (refused)" returned success (0). Neither is claimed.
- d1: the firewall rule is listed only after the change, not after the shutdown.
- d5b memory: "negative, non-ASCII and text values ignored" isn't shown by the log; not claimed.
- ArrayBolt3 role not asserted; named by handle.

# QubesOS/qubes-core-agent-linux#704: decision (RESUBMIT-V3, hold fix of 16 Dec 2026)

**Rewrite, code written again in this lane.** The posted head `4278ce10` (2 files, +309 -62, written by Gemini 4 Carbon) is
replaced by three commits on main `573c5c05`, final tree `3e2c1a389d96caff1d85c3e9a883ef02bf49e08b`:

1. `34ca3d37` "firewall: track the ICMP type of conntrack entries" (tree `f5fa520e`): the tuple becomes
   `(proto, dst, dport, icmptype)`, read from the original direction of the entry; no behaviour change, because entries
   without a destination port are still skipped. The two existing tests that spell out tuples get their fourth `None` here,
   so the fix commit touches no test.
2. `2e5c5bd1` "firewall: fix port-range check and portless conntrack drop" (tree `f9025fbd`): `qubesagent/firewall.py` only.
3. `e45d1016` "firewall: add tests for dropping blocked conntrack entries" (tree `3e2c1a38`): `test_011` to `test_013`.

Item kind `pr-revision`.

## Why the code was written again

The pre-judges held item RESUBMIT-V3-core-agent-linux-704 (automatic round 1): the 27 lines that the earlier tree
`d043d638` added to firewall.py were, unchanged, those of candidate `c3d9c2da` of lane RESUBMIT-CODE-core-agent-linux. That
lane ran on another lane host, left no transcript on aws2, and its summary names GPT 6.3 Astra as its active recovery model,
so the author of those lines can't be shown. Submitted code must be written by a Claude model and shown by a transcript.

So Claude Opus 5.5 (PI_MODEL `claude-opus-5-5`) wrote every firewall.py line of this tree in this lane's session of
16 Dec 2026 (started 06:16:55Z; commits at 06:21-06:23Z), in the checkout `work/wt-704`, from the behaviour that the earlier
records, the issue and the maintainers' code describe. It didn't copy the earlier lines. The tests (`test_firewall.py`) were
written by this lane on 16 Dec (01:16Z) and are kept unchanged, as are the commit layout and the third commit's message.
The first two commit messages were adjusted to where the code now does each thing.

How the new code differs from the earlier tree (same behaviour, same tests, all 38 pass):
- `conntrack_get_connections()` collects the `key=value` fields of the original direction into a dict and stops at the
  reply direction's second `src=`. The earlier tree broke out of the loop at the first `dport=` or `type=` and needed a
  `not dst` guard so that entries without either didn't take the reply's destination.
- `conntrack_drop()` adds `--dport` and `--<proto>-type` when the value `is not None`.
- One comment each on the two non-obvious mappings: an "unknown" protocol is deleted by its number, and rules name ICMPv6
  `icmp` (as `prepare_rules()` does).

## The problem (QubesOS/qubes-issues#11321)

A qube keeps using connections it opened before its rules were tightened. The forward chain accepts established traffic
before the per-qube rules, so qubes-firewall deletes the conntrack entries of connections that the new rules block. It
compares port-range bounds as strings (18080 doesn't match 2000-20000) and skips every entry without a destination port
(ICMP, GRE, ESP), so those connections keep working.

## Owner and the change

- Owner: `FirewallWorker.is_blocked()` decides whether the new rules still allow a tracked flow, mirroring the nft rules of
  `NftablesWorker.prepare_rules()`; `conntrack_get_connections()` parses `conntrack -L`; `conntrack_drop()` deletes one entry;
  `apply_rules_family()` is their only caller. All changes stay in these three functions.
- Bounds compared as numbers. Entries without a port are kept; port and DNS rules never match them (nft builds only
  `tcp dport`/`udp dport` matches for those); conntrack's `icmpv6` is compared as the rules' `icmp`; a rule's `icmptype` must
  equal the entry's original `type=`; `unknown` protocols are deleted by number (`conntrack -D --proto unknown` fails,
  `--proto 50` works).
- Why the ICMP type: once ICMP entries reach `is_blocked()`, a type-specific rule would otherwise delete allowed ICMP flows
  (`drop proto=icmp icmptype=13` would match an echo flow) or keep blocked ones. The live run shows both directions.
- One place per idea: `icmp`/`icmpv6` naming: 1 place on base (`prepare_rules()`, rule to nft), 2 on head (`is_blocked()`,
  conntrack to rule: the opposite direction on different data, no shared helper to call). Parsing of conntrack fields: 1 on
  base, 1 on head.
- Not changed: the two unrelated mismatches recorded earlier stay in the tracker (TRACKER-NOTES.md of lane
  RESUBMIT-CODE-core-agent-linux).

## Tests (three arms) and each commit on its own

Fedora 44 CI image, `./run-tests` then CI's shellcheck line (`ci/logs/`, summary in `CI-ARMS.md`): main 35 OK; commit 1
35 OK; commit 2 35 OK; commit 3 38 OK; main plus only the new tests (`c5dcd256`): `test_011`, `test_012`, `test_013` FAIL by
AssertionError; the final branch with commit 2 reverted (`5ad76527`): the same three FAIL by AssertionError. Shellcheck is
clean (113 files) everywhere.

## Live proof

The tree changed, so the live run was repeated for it on perf2bm (bare-metal Qubes OS 4.3.2, KSM off, boot_id
`2b9452b8-8c8e-474c-81a2-e988c10e27da`, 06:30:55-06:45:35Z): six arms with the same harness (`scripts/rv3-704.sh`, unchanged):
Fedora 44 stock 4.3.48, RPMs built from v4.3.48 plus these three commits (`...rv3cal704own`, firewall.py `68fe42af`) and the
same build with the fix reverted (`...rv3cal704ownctl`, `09b1294f`); Debian 13 stock and the two files copied in. Result as
before: stock and reverted keep the 18080 connection and the ping after every change; with the series the range rule stops
18080 (0 bytes), `icmptype=13` keeps the ping, `icmptype=8` and `drop proto=icmp` stop it; the allowed 30000 connection keeps
going (5000 bytes) and after reset new connections and pings work, no qubes-firewall journal error in any arm. Only change
in a number: the Debian patched arm counted 5000 bytes on 30000 in step 1 (4900 in the earlier run). No dom0 package change,
so no LOCK; NOTE START and END in /root/e2e/SWAP.log; 0 throwaway qubes left. Logs: proof folder `logs/live/`; the earlier
tree's run moved to `logs/earlier/d043d638/`.

## Size

`git diff --shortstat` against main: posted head 2 files changed, 309 insertions(+), 62 deletions(-); earlier revision
`d043d638` 120 insertions(+), 26 deletions(-) (non-test +28 -10); this tree 125 insertions(+), 31 deletions(-) (non-test
+34 -15). The parser's dict (8 lines out, 8 in) and the two comments account for the difference; nobody asked for a smaller
revision, and the shape round accepted the size (C3.1 reason in `SHAPE-CONTEXT.md`).

## Council

New council item RV3CAL-704-OWN for the new code: round 1, shape on tree `3e2c1a38`: clean, ship (critic GPT 6.3 Astra,
another family than the author; answers in its RESPONSES.md). The earlier tree's rounds RV3CAL-704 1-3 (plan, patch, shape)
and RCAL-704 1-2 judged the same behaviour and tests; their blocking points (fixtures in the fix commit, the ICMP type step,
the live proof, the IPv6 case) still hold as fixed in this tree.

## Texts

- body.md: the facts it states (symptom, cause, change, results, disclosure) are unchanged, so it isn't rewritten; only its
  proof link goes back to `PROOF_URL`, for the new proof page.
- Commit messages: commit 1 gains "Read these fields from the original direction of the entry only."; commit 2 drops
  "Use the original destination," (that now happens in commit 1). style-check: 0 failures; the one WARN per commit is the
  `firewall:` prefix, which this file's own history uses (`firewall: avoid crash on qubesdb long path errors`,
  `firewall: remove debug print`).
- Shape check: 0 failures. WARNs: size (reason above); test-copy (the six `conntrack -D` argument lists in the tests are
  the expected values of separate cases, not setup); old-tests (16 lines of existing tests change only to add the fourth
  tuple field).

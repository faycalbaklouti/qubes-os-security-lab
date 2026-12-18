# QubesOS/qubes-core-admin#1011: no two running qubes with one IP address behind a net qube (live test)

A clone that keeps the manually set IP address of a running qube starts next to it, and the net qube then applies the clone's firewall rules to both. This happened on stock dom0 4.3.53. With the pull request, qubesd refused to start the clone while the original ran. The test ran on 12 Dec 2026 on Qubes OS 4.3.2 under KVM. The logs are [before-stock.txt](logs/before-stock.txt) and [after-pr1011.txt](logs/after-pr1011.txt).

The pull request is still open on 18 Dec 2026, for QubesOS/qubes-issues#11365. Its description now links [a later test of the revised commit](../QubesOS__qubes-core-admin__1011-revision/README.md), run on 15 Dec on bare metal. This test used an earlier PR head.

## Result

The original qube had the manually set IP 10.137.0.250 and one firewall rule, `drop`. `qvm-clone` copied it with that IP, and the clone's firewall was then set to `accept`.

| Check | Stock 4.3.53 | With #1011 |
|---|---|---|
| `qvm-clone` of the running original | rc=0 | rc=0 |
| `qvm-start` of the clone while the original runs | starts, and both run with that IP | refused |
| Rule for that IP in the net qube | accept | drop |
| The original pings out, 3 sent | 3 echo requests left the net qube | 0 left |
| Regression: halt the original, start the clone | starts, `accept`, 3/3 | starts, `accept`, 3/3 |
| Regression: normal clone and start with automatic IPs | both start (.40, .41) | both start (.40, .41) |

The rule comes from the QubesDB of the net qube, `/qubes-firewall/10.137.0.250/`. It read `0000 = action=accept` on stock and `0000 = action=drop` with the PR.

With the PR, qubesd logged this refusal ([journal excerpt](logs/qubesd-journal-pr1011-refusal.txt)). The message repeats because the wrapper retried the start.

```text
address 10.137.0.250 is already used by another running qube on e2e-l4-fws
```

On stock, the 3 echo requests left the net qube, but the replies for 10.137.0.250 went to the clone instead of the original.

## What was tested

- PR head `a64b06faa969526518283c7f308504b3cb766ddb`, tested as a backport to Qubes OS 4.3. The backport is commit `369afb61b4fc96ace77a0f213d6ec84bee0448b9` on `v4.3.53`.
- The runtime changes in `qubes/vm/mix/net.py` and `qubes/app.py` are identical to the PR head. The test file kept its 4.3 version because of a context conflict ([backport-equivalence.txt](backport-equivalence.txt)).
- The build was `qubes-core-dom0-4.3.53-1.l4pr1011.fc41.noarch.rpm`, installed with `rpm -Uvh`. The signed stock `qubes-core-dom0-4.3.53-1.fc41` ran the "before" run and was installed again afterwards ([package-swaps.txt](logs/package-swaps.txt)).
- Qubes OS 4.3.2 ran as a KVM guest with Xen 4.19.6, dom0 boot_id `7f0f933a`. KSM was on at the KVM host, and nothing in this test depends on timing or memory.
- The net qube runs `qubes-firewall` from the stock agent 4.3.48.
- The script is [sadmin.sh](logs/sadmin.sh), case 1011. In the logs, the suffix after `e2e-l4-` identifies each qube: a11 is the original, b11 the clone and fws the net qube.

## Not covered

- Changes to `ip` or `netvm` while a qube runs, and IPv6. Unit tests cover these.
- `main` itself, which needs a Qubes OS 4.4 dom0.

## Files

- [logs/before-stock.txt](logs/before-stock.txt) and [logs/after-pr1011.txt](logs/after-pr1011.txt): the stock and PR runs.
- [logs/qubesd-journal-pr1011-refusal.txt](logs/qubesd-journal-pr1011-refusal.txt): the qubesd journal around the refusal.
- [logs/admin-1011.log](logs/admin-1011.log): the whole session, package swaps and both runs.
- [logs/package-swaps.txt](logs/package-swaps.txt): the package swaps, the checks after each one and the final restore.
- [logs/sadmin.sh](logs/sadmin.sh): the test cases.
- [logs/runadmin.sh](logs/runadmin.sh): the driver for the stock run, PR run and restore.
- [logs/admin-swap.sh](logs/admin-swap.sh): installs a package in dom0 and restarts qubesd.
- [logs/lib.sh](logs/lib.sh): helpers shared by the scripts.
- [backport-equivalence.txt](backport-equivalence.txt): a file-by-file comparison of the PR and backport changes.
- [logs/rpm-SHA256SUMS](logs/rpm-SHA256SUMS) and [logs/SOURCE_COMMIT](logs/SOURCE_COMMIT): the package hash and source commit.
- [traces.md](traces.md) and [tested-paragraph.md](tested-paragraph.md): the traces and test summary for the PR.

<!-- models: QubesOS/qubes-issues#11365 -->
## Models used for each step of QubesOS/qubes-issues#11365

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json: no session record of the finder) |
| verification | Claude Opus 5.5 and Gemini 4 Carbon (second-pass hostile review, 30 Nov, per attribution.json) |
| review | Claude Opus 5.5 (JQ-COMMENTS-20261214, earlier); this rework: plan council round 1 Gemini 4 Neon (GPT 6.3 Astra returned nothing), prose round 2 GPT 6.3 Astra, rounds 3 and 4 Gemini 4 Neon (round 4 clean) |
| text | Claude Opus 5.5 (prose_writer.py clean-context writer, then lane edits by Claude Opus 5.5), cuts by GPT 6.3 Astra (round 2) and Gemini 4 Neon (rounds 3 and 4); earlier versions Claude Opus 5.5 and Gemini 4 Carbon |
| kind judgement | unknown (original tag); kept [bug:low] by Claude Opus 5.5 in this lane, not disputed by the council critics |
<!-- /models: QubesOS/qubes-issues#11365 -->

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.

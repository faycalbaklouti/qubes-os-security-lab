guide read: qubes-core-agent-linux 2026-12-14T20:01:21Z
guide read: qubes-core-admin 2026-12-14T20:01:21Z
family guide read: agent-dom0 2026-12-14T20:01:21Z

## Upstream heads (fetched 2026-12-14T20:04Z)

- QubesOS/qubes-core-admin main a9419362d5b9acfb72f855c8037f8d7323180505 (4.4.1); release4.3 d092db8bd99f77b08eefa6e63e39b3313c26db34 (4.3.55); shipped tag v4.3.53 16d5a7333423497c0dcfd4ced50a69e958b0743b.
- QubesOS/qubes-core-agent-linux main 573c5c057134b6966c2d507e671d7f55dfbd5e1b; shipped tag v4.3.48 e1cf5585c03149ec9e331983515b0431779f2da0; qubesagent/firewall.py is the same file in both.
- Repositories (2026-12-14): qubes-core-dom0 4.3.53-1.fc41 is the newest in r4.3 current for dom0, none in security-testing; qubes-core-agent-networking 4.3.48-1.fc44 is the newest in current and security-testing (work/repo-versions.json).

## Owner note (qubes-code-quality C1.2)

1. Owner: `NetVMMixin.reload_firewall_for_vm()` in qubes/vm/mix/net.py, running in qubesd (dom0). It is the only code that writes `/qubes-firewall/<ip>/` into a net qube's QubesDB, and qubesd is the only place that knows when a qube stops or leaves a net qube.
2. Existing pieces reused: the loop over address families and the rm, write, trigger sequence of that function; the `domain-shutdown` handler `on_domain_shutdown_net` and the `property-pre-set:netvm` handler, which already handle a qube leaving; `TestQubesDB` from qubes/tests/vm/qubesvm.py and the `setup_netvms` fixture of TC_00_NetVMMixin.
3. Sibling entry points for the same state: `on_pre_spawn`, `on_net_domain_connect`, `on_firewall_changed`, `on_domain_started_net`, `on_domain_qdb_create` all call `reload_firewall_for_vm(vm)` to publish rules; none retracts them.
4. Places this patch changes: `reload_firewall_for_vm` (one keyword), `on_domain_shutdown_net` (one call), `on_property_pre_set_netvm` (one call); two tests in qubes/tests/vm/mix/net.py.

## Duplication counts (C3.7)

- Writers of `/qubes-firewall/<ip>/` in qubes/: 1 place on base, 1 on head.
- `for addr_family in (4, 6)` loops over a qube's addresses for the firewall: 1 on base, 1 on head.
- Calls of `reload_firewall_for_vm`: 5 on base, 7 on head (the two new callers are the two leave events; no caller repeats another one's condition).

## Must keep working (C1.5), checked on stock and on the patched package

Start, restart and in-qube poweroff of a qube with address rules and with a hostname rule; rule change on a running qube; moving a running qube between net qubes, to none and back; netvm reset to the default; net qube restart under a running client; client or disposable stopping while its net qube shuts down (qubesd journal, disposable removal); pause, change netvm, unpause; two qubes with one manually set address used in turn; qubes-firewall restart in the net qube; IPv6 enabled on both net qubes and on only one; a Debian 13 net qube; the net qubes run the released agent (new qubesd with old agent). Not run: qubes-mirage-firewall (source read: no rules means drop, dao.ml read_rules).

## Session 2 (2026-12-15T03:09:38Z)

Resumed at 2026-12-15T03:04Z. Model: the session started on anthropic/claude-fable-5-2; the retry engine moved it to ai-gateway-anthropic/claude-fable-5-2 and then to ai-gateway-anthropic/claude-opus-5-5 after provider failures (not a refusal) at about 2026-12-15T03:09:38Z. Work from that point is by Claude Opus 5.5 until the session returns to Fable; the item records which model wrote what.

Host state at resume (perf2bm, boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da): stock qubes-core-dom0-4.3.53-1.fc41 restored at 2026-12-14T23:18:22Z by the window trap, rpm -V clean (only the pre-existing /var/run/qubes mode), no holder of /root/e2e/LOCK; throwaway qubes e2e-f2f-* still present; lane EXP-U59 active on the host.

## Session 3 (2026-12-15T14:36Z, model anthropic/claude-opus-5-5, writer under the 15 Dec rule)

Resume state: the bare-metal host (boot_id 2b9452b8-8c8e-474c-81a2-e988c10e27da) ran the final-tree job (stock, patched, stock again; host lock taken 14:31:35Z, JOB end 15:34:12Z, stock qubes-core-dom0-4.3.53-1 restored, rpm -V clean except the pre-existing /var/run/qubes mode, KSM 0). Raw results copied to proof-raw/run-20261215-4477a14e. Throwaway qubes e2e-f2f-* and /root/e2e/EXP-11352-F2-FABLE removed at 15:52Z (SWAP.log END note, "left on the host: nothing").

Provenance check of the code (transcripts attempt-2 and attempt-6): the Opus 5.5 code of 03:25-03:46Z was replaced by Fable 5.2's rewrite from main in attempt 6 (09:54-09:56Z: block_in_netvm(), reload_firewall_for_vm(attached=), the three callers, test_147 and test_181). Opus 5.5 changes after 10:13Z (15 Dec writer rule): the paused-branch comparison (round 8), the block_in_netvm() docstring (round 10), the test fixture change (round 7) and the paused default-netvm sub-test (round 8), and the commit message. Nothing from the 03:09-04:01Z Opus span is in the final tree or texts.

This session: commit message amended three times (council rounds 10, 12, 14; commits 57c939c6, 032f3873, 2df43bba; tree 4477a14e unchanged); patch rounds 12, 14 (GPT only), 16 (clean, all three families); shape rounds 13 (clean) and 15 (clean, all three families); PR text rewritten from the final run (rounds pr-2, pr-3, pr-4); #6733 comment rewritten (rounds 2 to 6); proof README rewritten; proof folder rebuilt from the final run with patch/merge-check.txt; fresh duplicate check (work/dupcheck/DUPCHECK-20261215e.md).

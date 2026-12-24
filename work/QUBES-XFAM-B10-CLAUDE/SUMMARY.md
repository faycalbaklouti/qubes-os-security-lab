# QUBES-XFAM-B10-CLAUDE Summary

Read-only cross-family review of 8 entries from `/srv/lanes/QUBES-HARNESS-BATCH10` on `<runner>`, checked against the pinned `r44` and `r43` trees under `/srv/lanes/qubeswave/trees/` and existing records under `/srv/lanes/tracker-push/`. The reference notes in `/srv/lanes/QUBES-CLAIM-AUDIT-B10-ASTRA/VERDICTS.tsv` were used only as prompts; every verdict below was rechecked against the source and saved harnesses. No live VM changes were made.

Model: `claude-sonnet-5-6` (PI_MODEL; provider `ai-gateway-anthropic`).

## Outcome Counts

- confirmed-source: 2 (`Q44-G-0090-02`, `Q44-G-0095-03`)
- needs-live-verification: 4 (`Q44-G-0074-01`, `Q44-G-0086-02`, `Q44-G-0101-04`, `Q44-G-0039-02`)
- duplicate: 1 (`Q44-G-0046-01`)
- refuted: 1 (`Q44-G-0044-03`)
- harness_valid: yes 2, partial 6, no 0

## Per-Lead Summary

| lead_id | verdict | tag | r44 | r43 | harness | main point |
|---|---|---|---|---|---|---|
| Q44-G-0044-03 | refuted | ungraded | no | no | yes | TypeVM/TagVM do not match "@adminvm"; both r44 and r43 tests explicitly expect this, so it is test-encoded design rather than a source defect. |
| Q44-G-0046-01 | duplicate | ungraded | yes | yes | partial | Duplicate of EXP-U17-02; live proof corrected scope to dom0 user/qubes, not root. Harness mis-checks the include.Replace output path and reuses one policy dir. |
| Q44-G-0090-02 | confirmed-source | [bug:low] | yes | yes | yes | Setter-less Qubes.default_kernel feeds printable input to validate_kernel; absolute/../ paths escape /var/lib/qubes/vm-kernels and expose a dom0 path oracle. Harness calls the helper directly. |
| Q44-G-0074-01 | needs-live-verification | ungraded | yes | unknown | partial | h05 proves unfiltered reverse evdev forwarding on pipe/socketpair; kernel injection, grab/release, autorepeat and power-key effects are untested. r43 tree absent (4.3 inventory says 1.0.47). |
| Q44-G-0086-02 | needs-live-verification | ungraded | yes | yes | partial | Unanchored ifname= matches guest boot-mode.kernelopts in -append; source trace and a live dm-argv proof support it, but h06 runs only the extracted block under BusyBox 1.36.1 with fake VM/dm_args. Impact is stubdomain-local; HVM (not default pvh) is a precondition. |
| Q44-G-0095-03 | confirmed-source | [bug:low] | yes | yes | partial | Deserialize resolves untrusted frontend_domain through app.domains before permission; missing names return ProtocolError(name). Auto-attach Assign also stores a forged frontend_domain. h08 uses a fake map and manual mode only. |
| Q44-G-0101-04 | needs-live-verification | ungraded | yes | yes | partial | Script opens the qubesd-returned PTY path after qubesd exits under a per-target lock; h09 demonstrates path reuse with shims, but real xenconsoled allocation/timing is untested. |
| Q44-G-0039-02 | needs-live-verification | ungraded | yes | yes | partial | process_io.c exit(1) is source-confirmed on malformed headers and skips caller cleanup; h12 only links the library (r44), its cleanup marker is harness code, and policy_exec uses -c so -k bypass is limited to direct qrexec-client -k without -c. |

## Files

- `/srv/lanes/QUBES-XFAM-B10-CLAUDE/VERDICTS.tsv`: 8 data rows plus header.

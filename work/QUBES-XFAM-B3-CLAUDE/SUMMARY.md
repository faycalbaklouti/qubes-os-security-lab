# QUBES-XFAM-B3-CLAUDE Summary

Read-only source and test-fixture review on `<runner>` of 7 entries from `/srv/lanes/QUBES-HARNESS-BATCH3` against pinned `trees/r44` and `trees/r43`, reference notes `/srv/lanes/QUBES-CLAIM-AUDIT-B3-ASTRA/VERDICTS.tsv`, and tracker records in `/srv/lanes/tracker-push`. No exploits, live VM changes, or harness executions were performed.

Model ID: `claude-sonnet-5-6`.

## Verdicts

| lead_id | verdict | tag | r44 | r43 | harness | short result |
|---|---|---|---|---|---|---|
| Q44-G-0164-01 + Q44-G-0164-02 | confirmed-source | [bug:low] | yes | yes-unmirrored | partial | Service start-time stat check lets parked connections sign after AUTOACCEPT expiry; -lt allows AUTOACCEPT=0 same-second and backward-clock bypass. Source and local gpg harness confirmed; zenity/notify/qrexec are stubbed and r43 tree is absent. |
| Q44-G-0167-01 | confirmed-source | [bug:low] | yes | yes-unmirrored | partial | Blocking write() in multiplex.c process_in + unmonitored client EOF leaves real gpg-server/gpg deadlocked after client disconnect. Harness confirms the deadlock; live qrexec slot exhaustion is unrun. |
| Q44-G-0162-01 | confirmed-source | [bug:mid] | yes | yes | yes | Byte-identical receive.py in r43/r44 has quadratic regex work and UCS-4 RAM amplification on untrusted SyncAppMenus input. Default policy allows any qube; 99,999-line totals are extrapolated and live dom0 OOM is unmeasured. Availability/DoS only. |
| Q44-G-0008-01 + Q44-G-0008-03 | needs-live-verification | [bug:low] | yes | partial | partial | fetch_qubes_clipboard_using_qrexec lacks the timestamp comparison (r44 and r43); r44 handle_clipboard_data_image allocates/reads up to the default 32 MiB before checking clipboard_requested (r44-only). Harness hardcodes stale T1 for the fetch path; real event/lock interleaving and live QWT proof remain open. Leftover .image is not pasted. |
| Q44-G-0009-01 | duplicate | [sec:mid] | yes | yes | partial | Same source as GUID-01/XORG-X11-01: XQueryKeymap + MSG_KEYMAP_NOTIFY on unfocused EnterNotify, live-proven as G1A-G1F on bare-metal 4.3.2 <bare-metal-host>. test_10 stubs XQueryKeymap and calls the handler directly; tracker notes say second-family verification is pending. |
| Q44-G-0031-02 | needs-live-verification | [bug:low] | yes | yes | partial | Source path allows >4 KiB service_name and the victim daemon exits on a >4096-byte control-vchan send. test_11 mocks ring sizes and skips policy; live Xen check that dom0 libxenvchan accepts a guest-widened 64 KiB ring is required. Overlaps #11377 / withdrawn #261 / advisory 25; DoS only. |
| Q44-G-0083-02 | code-note | [bug:low] | yes | partial | no | r44 patch adds unchecked pixman_image_set_destroy_function(surface->image, ..., NULL) after an allocation; r43 has no such destroy call. xen_refs leak and assert(data != NULL) are already tracked (ADV:38/ADV:30). test_12 is a standalone mock with fabricated linesize=1001 and does not demonstrate real QEMU reachability. |

## Notes and limits

- r44 source trees inspected: split-gpg v2.0.89 (`7cf7339`), desktop-linux-common (`992d022`), gui-daemon (`cd07ead`), core-qrexec (`b36b251`), vmm-xen-stubdom-linux (`33cfacf`). r43 has desktop-linux-common (`3667bff`), gui-daemon (`89e98a4`), core-qrexec (`205db68`), and vmm-xen-stubdom-linux (`45b6b86`); split-gpg has no separate r43 tree.
- The r44/r43 diffs for receive.py are empty; xside.c keymap and clipboard code, qrexec-daemon paths, and stubdom patch hunks were read directly rather than inferred from the reference notes.
- `test_01`, `test_03`, `test_07`, `test_09`, `test_10`, `test_11`, and `test_12` sources and logs were checked against the pinned source. `Q44-G-0009-01` is the only duplicate in the batch; `Q44-G-0031-02` and `Q44-G-0083-02` carry the documented partial overlaps.
- No claim of live Qubes/Xen behavior is made where the harness used stubs, mocks, hardcoded timestamps, or extrapolated counts.

Model ID: `claude-sonnet-5-6`.

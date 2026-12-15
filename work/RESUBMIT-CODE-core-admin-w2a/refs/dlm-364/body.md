Defers reading per-qube disk usage in `qui-domains` until a row's tooltip is actually queried, avoiding hundreds of Admin API calls at widget startup.

Currently, `VMName.__init__` calls `update_tooltip()` up to four times when creating each row (`qui/decorators.py:98-101`), querying volume usage even for hidden halted qubes. Because `0` is treated as "not read yet" (`:177`), qubes using 0 bytes are re-queried on every later tooltip update.

### Change

- Read disk usage on the first `query-tooltip` signal for hidden/added rows and cache it (including `0`). Running qubes at widget startup are still read at startup.
- If `qubesd` is unreachable during a query (e.g. restarting), log one warning, skip the tooltip, and retry on the next query.

### Verification

- Unit tests: 3 new tests (fail on `main`, pass here; 447 total passing; `pylint` 10.00/10 and `black` clean).
- Mock Admin API call counts (identical tooltip output):

| Scenario | `main` | With PR |
|---|---:|---:|
| Creating one row (non-zero / 0 B) | 6 / 14 calls | 0 calls |
| First tooltip hover on a row | 0 calls | 6 calls (0 thereafter) |
| Widget start (35 qubes, 30 halted) | 323 calls | 18 calls |

- GTK under Xvfb and live Qubes OS 4.3.2 `dom0` Xfce session (`:0`, backported to the installed `v4.3.26` baseline): stock issued 30 disk-usage queries to `qubesd` for one halted qube before interaction, while the patched widget issued 0 until the first mouse hover, then 6, and 0 on later hovers. The first hover over a row still performs a synchronous `qubesd` read (matching the existing event handlers).
- 4.3 & overlaps: R4.3 has the same code (`qui/decorators.py:123`) but does not cherry-pick cleanly; I can send a `release4.3` backport if wanted. `git merge-tree` shows no conflict with #346 or #358.

Written with AI assistance.
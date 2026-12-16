BLOCKING: none

NON-BLOCKING:
- `qubes-keepass-dom0.sh:20-22` | The smallest fix is to return the first window ID instead of the last whitespace-separated field. The diff does only that for the two observed formats.
- `qubes-keepass-dom0.sh:8-23` | `get_id()` owns the lookup. Line 20 reads the property, line 21 removes the prefix, and line 22 removes any additional IDs. No other location repeats this work.
- `qubes-keepass-dom0.sh:26-53,77-79` | Searched the repository for `_NET_ACTIVE_WINDOW`, `get_id`, `xprop`, window IDs and test fixtures. `get_xprop()` already uses shell parameter expansion but requires a window ID and handles string and integer properties only. No reusable window ID parser or fixture exists.
- `qubes-keepass-dom0.sh:19-22` | Delete nothing. The comment explains why both expansions are needed. No branches or tests were added, and no existing tests changed.
- `qubes-keepass-dom0.sh:21-22` | The replacement of `##` with `#` and `%%` preserves single-ID output. A missing property now returns the diagnostic rather than its last word; neither supplies a valid window ID. No defaults or caller conditions change.

CHOICE: n/a

VERDICT: ship

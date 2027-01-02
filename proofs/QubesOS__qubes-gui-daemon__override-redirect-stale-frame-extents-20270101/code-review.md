# Independent Cross-Family Code Review Record (Rounds 1 to 2)

All code and shape reviews were conducted read-only by `GPT-6.3 Astra` against commits written by `Claude Sonnet 5.5`. Round 2 passed the single-hunk commit.


---

## Round 1

VERDICT: FAIL

The override-redirect path no longer subtracts stale frame offsets. But an ordinary managed window can lose its current offsets and move right and down by the decoration size. Shrink the patch before shipping.

| Reviewed | Git object |
|---|---|
| Branch | `fix/w55-t1-01-frame-extents-or` |
| Base and sole parent | `954b409b8107e5b9ffd1c4fff845fef77f3340ab` |
| Commit | `373a79820e570c4294438844b4f5e2b49c5c8a10` |
| Tree | `7908098d640208b712451ea008811af6d4c76a95` |

## Two managed-window regressions

1. `gui-daemon/xside.c:2032-2039`: A queued `ReparentNotify` describes a past parent, not necessarily the current one. During WM replacement, xfwm4 can return the client to root, then the replacement can frame it and publish fresh `_NET_FRAME_EXTENTS` before guid handles the first event. The root handler deletes the **new** property on the same client XID. The next reparent handler records the new parent but does not restore the property. Subsequent moves fall back to unadjusted coordinates even with a nonzero frame ID. `SUMMARY.md` assumes the WM's write always comes last. It need not.

2. `gui-daemon/xside.c:2128, 2459-2489, 5513-5525`: A zero `local_frame_winid` does not prove that the server has not yet framed the client. The loop handles one X event, then may handle a VM message. With `ReparentNotify` still queued, a changed `MSG_CONFIGURE` with no outstanding acknowledgement can reach the move while valid extents already exist. The base reads them; this branch skips them. With normal northwest gravity, xfwm4 adds left/top to the request. For example, with offsets `(4,24)`, an unconstrained content move to `(200,150)` can land at `(204,174)` instead. This is an illustrative calculation, not a measured result.

The first managed `handle_map()` itself does **not** call `moveresize_vm_window()`. Only an override-redirect window needing correction takes that branch (`3951-3959`). `map_vm_window()` records the pending managed request and calls `XMapWindow` (`2096-2103`). xfwm4 reparents, configures and publishes the extents. Once guid has recorded the parent and the property is intact, subtraction is unchanged. `process_xevent_configure()` translates real framed events to root coordinates and uses synthetic coordinates directly (`2362-2404`). It reports the resulting position; only override-redirect windows get a corrective move.

WM reference: local Qubes xfwm4 4.18.0 source in `fix-w53-xfwm4/src/xfwm4-4.18.0/src/`, `client.c.orig:654-656, 691-694, 1294, 2049, 2120, 2156, 2222-2244, 2275-2356`, `events.c:1133-1176, 1340-1341`, `hints.c:602-616`. These are source-level event orderings, not a live Qubes reproduction.

## Removal-only review

Keep the decision in `moveresize_vm_window()`, the only consumer. Drop the two frame-property deletion hunks and their comments. Drop the `local_frame_winid` conjunct and the comment that assumes the cached parent is authoritative. The existing non-docked branch and the new `!override_redirect` guard suffice for the stated override-redirect bug. This preserves the base's normal managed lookup. No helper or extra map hook is needed. The existing atom-list helper requests `XA_ATOM`, not `XA_CARDINAL`.

`handle_unmap()` deletes before `XWithdrawWindow()` (`3992-3996`), not after the WM releases the client. It can remove still-current metadata and cannot prevent a later WM write. `handle_map()` deletes only `XA_WM_TRANSIENT_FOR` (`3946-3947`), not frame extents.

An absent property on a valid client is harmless. Destroying the frame alone does not invalidate the client XID. Normal guid destruction removes the lookup entry (`3414-3443`), so late events fail the lookup (`814-824`). If the client itself is already gone externally, `XDeleteProperty` can raise `BadWindow`. Unlike `X_GetProperty` and `X_UnmapWindow`, `X_DeleteProperty` is not exempt from fatal handling (`xside.c:250-278`, `xside.h:64`). No such error was observed live.

## Checks that passed

- The nested guards implement all three requested predicates. The docked translation is unchanged. The read checks `Success`, `XA_CARDINAL`, format 32 and four returned items (`desktop_coordinates_size == 4`). The pointer starts null. Every non-null result reaches one `XFree`, including rejected replies. Keep the format and cleanup checks. Four returned items do not prove exactly four stored items: the read caps the result at four and ignores `bytesleft`.
- The exported patch matches Git. Only `gui-daemon/xside.c` changed (+27/-15). All 77 tracked files in `build-main` match the reviewed tree. Against `v4.3.23` (`f79fafb3ea6ad21e9f15467816f082a72e78814a`), only `xside.c` differs among 74 tracked files. Its `.orig` matches the tag. All three hunks including context match main apart from offsets -254, -254 and -288.
- `build-main-base954b409.log` and `build-4.3.23.log` each show four compilations with `-Wall -Wextra -Werror -Werror=missing-prototypes`, then a link, with no diagnostics. Only main adds `-I/gc/include`. Both executables match their build outputs byte for byte and their SHA-256 values in `SUMMARY.md`. Debug lines place the two deletes and property read at the patched locations in both binaries. The logs do not show compilation of the three linked `gui-common` objects or an explicit exit code. This was an artifact check, not a rebuild or live test.
- Author and committer: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. No trailers. Subject: 53 characters. `git diff --check 954b409b8107e5b9ffd1c4fff845fef77f3340ab 373a79820e570c4294438844b4f5e2b49c5c8a10` returned 0 without output. The worktree was clean.


---

## Round 2 (Final PASS)

VERDICT: PASS

Round 2 resolves both managed-window regressions from round 1. No further removals are needed. Shape decision: ship this exact tree.

| Reviewed | Value |
|---|---|
| Branch | `fix/w55-t1-01-frame-extents-or` |
| Base and sole parent | `954b409b8107e5b9ffd1c4fff845fef77f3340ab` |
| Commit | `fa5152419c54dee0501971b32e97985b5ae6158b` |
| Tree | `c85cf4d6bc832aed6ed609727e852982dd662e50` |

## Removal-only review

Only `moveresize_vm_window()` changed (`gui-daemon/xside.c:2117-2137`, one hunk, +18/-13). `process_xevent_reparent()` and `handle_unmap()` match the base byte for byte. Neither deletes the window manager's frame extents. The lookup no longer depends on `local_frame_winid`, so a pending reparent event cannot suppress it.

The docked path is unchanged. Other windows start with the requested coordinates. Override-redirect windows skip the lookup. For managed windows, guid subtracts left and top only on `Success`, `XA_CARDINAL`, format 32 and four returned items. The pointer starts null. One `XFree` covers every non-null reply, including rejected replies. The decision belongs at this sole consumer; no other handler or helper needs to change.

## Checks

`style-check --kind commit-msg --repo QubesOS/qubes-gui-daemon` on the raw commit message returned 0 failures and 0 warnings. `--kind shape` against the base above returned 0 failures and 2 warnings. Both commands exited 0.

- `size`: The 31 changed lines move the coordinate defaults before the guarded read and separate cleanup from validation within one block.
- `same-stmt`: The guard occurs twice on the base and three times on the tip. The other uses track map requests and set border width, not frame offsets.

`git diff --check 954b409b8107e5b9ffd1c4fff845fef77f3340ab..HEAD` exited 0 with no output. The worktree was clean. The exported `0001-xside-no-frame-extents-for-override-redirect-windows.patch` matched `git format-patch -1 --stdout HEAD` byte for byte.

## Build evidence

All 77 tracked main inputs match the reviewed tree. Of 74 tracked files at `v4.3.23` (`f79fafb3ea6ad21e9f15467816f082a72e78814a`), only `gui-daemon/xside.c` differs. Applying the complete hunk in memory at offset -254 with no fuzz reproduced that file exactly.

`build-main-base954b409.log` and `build-4.3.23.log` each show seven compilations with `-Wall -Wextra -Werror -Werror=missing-prototypes`, one link, zero warnings and `make exit code: 0`. Only main uses `-I/gc/include`. Both exported executables match their build outputs byte for byte. Debug lines place the property read and cleanup at 2126/2136 on main and 1872/1882 on the release.

| Artifact | SHA-256 matching `SUMMARY.md` |
|---|---|
| Exported patch | `f70f62d8fba3d295f8bc1ffcee63b2ea01e736d6d250b6f5283b53bab0b378ef` |
| `qubes-guid-main-patched` | `c0ca6931bfbdddb1a1042ed0e3a55d024b785e70f3ef5302e3b73205c0749e75` |
| `qubes-guid-4.3.23-patched` | `ee11327f2e04778058e81760574150b6d11e9155ee7c73c2872a700d1d5cdbca` |

This was a read-only source and artifact review, not an independent rebuild or live Qubes test.

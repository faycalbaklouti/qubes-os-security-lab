# qubes-gui-agent-wayland: two small defects removed from PR #1 (tracker only)

These two changes were part of the first version of QubesOS/qubes-gui-agent-wayland#1. They are separate problems
from the clipboard size bug, so the revision of 16 Dec drops them. Neither was run live, and no user has reported
either one, so they stay here instead of becoming a PR (non-security, found by code reading).

## 1. NULL parent read in `qubes_xwayland_surface_set_parent()` (`cbits/qubes_xwayland.c`, base `f1d8c10`)

```c
parent = surface->parent;
parent_view = parent->data;   /* read before the NULL check below */

if (parent) {
```

The function itself expects `surface->parent` to be NULL sometimes (it has an `else` branch for that case), but
the read happens before `if (parent)`, so on that path the compositor would dereference NULL when XWayland is
enabled. Whether wlroots 0.16 emits `set_parent` with a NULL parent (for example when a transient-for hint is
cleared) was not checked. Fix: move `parent_view = parent->data;` into the `if (parent)` block.
Not reproduced live; the earlier proof ran with `--xwayland=false`.

## 2. `memcpy()` with length 0 in `qubes_data_source_create()` (`cbits/qubes_data_source.c`)

`memcpy(data->data, (char *)ptr, (size_t)len);` runs for an empty clipboard too. When `len` is 0 the caller's `ptr`
may be NULL, which is undefined behaviour in C even for a 0-byte copy (UBSan reports it); in practice glibc does
nothing. Fix if wanted: `if (len > 0)` before the copy. Low value; listed for completeness.

Origin: both were in the Gemini 4 Neon commit `5f4717219b39` (PR #1 as opened on 11 Dec). Note written by
Claude Opus 5.5 in lane RESUBMIT-V3-gui-agent-wayland.

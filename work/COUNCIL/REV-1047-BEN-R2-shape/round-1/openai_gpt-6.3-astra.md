BLOCKING: none

NON-BLOCKING:
- The smallest fix is to keep the first successful guest type read on the AdminVM instance. The revision against `93d29d8e` does only that and adapts its tests. | Keep both changes. They answer [Ben's request](https://github.com/QubesOS/qubes-core-admin/pull/1047#discussion_r4985994086).
- `AdminVM.virt_mode` owns the value. `qubes/vm/adminvm.py:142` initializes it, `197–198` returns a cached value, `200–201` reads and normalizes it, and `202–204` handles failure or returns the result. | Keep this single lookup. No other function computes, filters or schedules it.
- I searched `qubes/` for `guest_type`, `_virt_mode`, `start_time` and `stateless_property`. The existing pattern is `AdminVM.start_time` at `qubes/vm/adminvm.py:159–173`. The decorator at `qubes/__init__.py:476–487` already handles read-only access. | Keep the instance cache and the existing `TC_00_AdminVM` fixture at `qubes/tests/vm/adminvm.py:35–42`.
- Neither revised test merely exercises a guard. `qubes/tests/vm/adminvm.py:82–97` checks recovery after errors, one open across three successful accesses and rejected assignment. Lines `99–103` check PVH on a fresh instance. | Delete no hunks, branches or tests. The separate instance prevents the earlier PV result from masking PVH.
- The revision changes no operators, defaults or public return values. Failed reads still return `""` and retry. The ten later commits are unchanged against the reviewed PR head. | Describe the guarantee as one successful read per instance, since failed attempts can open the file again. Reviewed tree: `2cd6633452328da91302d525adca556e6f17c4a5`.

CHOICE: n/a

VERDICT: ship

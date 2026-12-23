#!/usr/bin/env python3
import asyncio
import json
import os
import sys
import tempfile
from unittest import mock

TREES = "<lanes>/qubeswave/trees"


def make_lvs_json(extra_lvs=()):
    lvs = [
        {
            "vg_name": "qubes_dom0",
            "pool_lv": "",
            "lv_name": "vm-pool",
            "lv_size": "107374182400B",
            "data_percent": "10.0",
            "lv_attr": "twi-aotz--",
            "origin": "",
            "lv_metadata_size": "1073741824B",
            "metadata_percent": "5.0",
        },
        {
            "vg_name": "qubes_dom0",
            "pool_lv": "vm-pool",
            "lv_name": "vm-victim-private",
            "lv_size": "2147483648B",
            "data_percent": "25.0",
            "lv_attr": "Vwi-a-tz--",
            "origin": "",
            "lv_metadata_size": "",
            "metadata_percent": "",
        },
    ]
    for lv_name in extra_lvs:
        lvs.append(
            {
                "vg_name": "qubes_dom0",
                "pool_lv": "vm-pool",
                "lv_name": lv_name,
                "lv_size": "2147483648B",
                "data_percent": "26.0",
                "lv_attr": "Vwi-a-tz--",
                "origin": "vm-victim-private",
                "lv_metadata_size": "",
                "metadata_percent": "",
            }
        )
    return json.dumps({"report": [{"lv": lvs}]})


async def run_for_tree(rel: str):
    tree = f"{TREES}/{rel}/qubes-core-admin"
    print(f"\n================ TREE: {rel} ({tree}) ================")
    for m in list(sys.modules):
        if m == "qubes" or m.startswith("qubes."):
            del sys.modules[m]
    sys.path.insert(0, tree)
    try:
        with tempfile.TemporaryDirectory(prefix=f"h08_{rel}_") as td:
            state_file = os.path.join(td, "lvs_state.json")
            gate_file = os.path.join(td, "gate_release")
            started_file = os.path.join(td, "slow_lvs_started")

            with open(state_file, "w") as f:
                f.write(make_lvs_json())

            lvs_shim = os.path.join(td, "fake_lvs.sh")
            with open(lvs_shim, "w") as f:
                f.write(
                    "#!/bin/sh\n"
                    f"SNAP=$(cat {state_file})\n"
                    f"if [ ! -f {started_file} ]; then\n"
                    f"  touch {started_file}\n"
                    f"  while [ ! -f {gate_file} ]; do sleep 0.01; done\n"
                    "fi\n"
                    "printf '%s\\n' \"$SNAP\"\n"
                )
            os.chmod(lvs_shim, 0o755)

            import qubes.storage.lvm as lvm_mod
            lvm_mod._init_cache_cmd = [lvs_shim]

            recorded_lvm_cmds = []

            async def fake_qubes_lvm_coro(cmd, log=None):
                recorded_lvm_cmds.append(list(cmd))
                return ""

            pool = lvm_mod.ThinPool(
                name="vm-pool",
                volume_group="qubes_dom0",
                thin_pool="vm-pool",
                revisions_to_keep=2,
            )
            vol = lvm_mod.ThinVolume(
                name="private",
                pool=pool,
                volume_group="qubes_dom0",
                vid="qubes_dom0/vm-victim-private",
                rw=True,
                save_on_stop=True,
                snap_on_start=False,
                size=2147483648,
                revisions_to_keep=2,
            )

            with mock.patch.object(lvm_mod, "qubes_lvm_coro", side_effect=fake_qubes_lvm_coro):
                task_a = asyncio.create_task(lvm_mod.reset_cache_coro())
                while not os.path.exists(started_file):
                    await asyncio.sleep(0.01)

                with open(state_file, "w") as f:
                    f.write(make_lvs_json(["vm-victim-private-snap"]))
                await lvm_mod.reset_cache_coro()
                t_fresh = lvm_mod.size_cache_time
                has_snap_before = vol._vid_snap in lvm_mod.size_cache
                print(
                    f"[8A-FRESH] snap_in_cache={has_snap_before} "
                    f"is_dirty={vol.is_dirty()} cache_keys={sorted(lvm_mod.size_cache.keys())}"
                )

                open(gate_file, "w").close()
                await task_a
                t_stale = lvm_mod.size_cache_time
                has_snap_after = vol._vid_snap in lvm_mod.size_cache
                print(
                    f"[8A-CLOBBERED] snap_in_cache={has_snap_after} "
                    f"is_dirty={vol.is_dirty()} time_bumped={t_stale >= t_fresh} "
                    f"cache_keys={sorted(lvm_mod.size_cache.keys())}"
                )

                recorded_lvm_cmds.clear()
                async with vol._lock:
                    committed = await vol._commit()
                print(
                    f"[8B-SILENT-SKIP] _commit() returned {committed} "
                    f"lvm_cmds={recorded_lvm_cmds}"
                )

                recorded_lvm_cmds.clear()
                with mock.patch("os.path.exists", return_value=True):
                    await vol.start()
                print(
                    f"[8B-DATA-LOSS-START] vol.start() ran lvm_cmds={recorded_lvm_cmds} "
                    f"destroyed_uncommitted_snap={any(c[0] == 'remove' and c[1] == vol._vid_snap for c in recorded_lvm_cmds)}"
                )

                os.unlink(started_file)
                os.unlink(gate_file)
                with open(state_file, "w") as f:
                    f.write(make_lvs_json())
                task_imp = asyncio.create_task(lvm_mod.reset_cache_coro())
                while not os.path.exists(started_file):
                    await asyncio.sleep(0.01)

                with open(state_file, "w") as f:
                    f.write(make_lvs_json(["vm-victim-private-import"]))
                await lvm_mod.reset_cache_coro()
                try:
                    vol.abort_if_import_in_progress()
                    guard_before = "NOT_RAISED"
                except Exception as e:
                    guard_before = f"RAISED {type(e).__name__}: {e}"

                open(gate_file, "w").close()
                await task_imp
                try:
                    vol.abort_if_import_in_progress()
                    guard_after = "BYPASSED (no exception)"
                except Exception as e:
                    guard_after = f"RAISED {type(e).__name__}: {e}"
                print(f"[8C-IMPORT-GUARD] before_clobber={guard_before} | after_clobber={guard_after}")
    finally:
        sys.path.remove(tree)


async def main():
    await run_for_tree("r44")
    await run_for_tree("r43")


if __name__ == "__main__":
    asyncio.run(main())

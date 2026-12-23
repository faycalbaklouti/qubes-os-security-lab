#!/usr/bin/env python3
import os
import pathlib
import sys
import tempfile
import tracemalloc

TREES = "<lanes>/qubeswave/trees"


def run_for_tree(rel: str):
    tree = f"{TREES}/{rel}/qubes-core-qrexec"
    print(f"\n================ TREE: {rel} ({tree}) ================")
    for m in list(sys.modules):
        if m == "qrexec" or m.startswith("qrexec."):
            del sys.modules[m]
    sys.path.insert(0, tree)
    try:
        from qrexec.policy.admin import PolicyAdmin
        from qrexec.policy.parser import FilePolicy, ValidateParser

        with tempfile.TemporaryDirectory(prefix=f"h06_{rel}_") as td:
            pdir = pathlib.Path(td) / "policy.d"
            inc = pdir / "include"
            inc.mkdir(parents=True)
            admin = PolicyAdmin(pdir)

            try:
                admin.handle_request("policy.Replace", "30-cycle", b"new\n!include 30-cycle.policy\n")
                print("[6A] self-include -> UNEXPECTED SUCCESS")
            except Exception as e:
                print(f"[6A] self-include raised {type(e).__name__}: {str(e)[:120]}")

            try:
                admin.handle_request("policy.Replace", "31-dircycle", b"new\n!include-dir .\n")
                print("[6B] !include-dir . -> UNEXPECTED SUCCESS")
            except Exception as e:
                print(f"[6B] !include-dir . raised {type(e).__name__}: {str(e)[:120]}")

            leaf_lines = "".join(f"test.Svc{i} * @anyvm @anyvm deny\n" for i in range(20))
            admin.handle_request("policy.include.Replace", "dag0", ("new\n" + leaf_lines).encode())
            levels = 6
            fanout = 4
            for lvl in range(1, levels + 1):
                body = "new\n" + "".join(f"!include include/dag{lvl-1}\n" for _ in range(fanout))
                admin.handle_request("policy.include.Replace", f"dag{lvl}", body.encode())

            total_disk_bytes = sum(f.stat().st_size for f in pdir.rglob("*") if f.is_file())

            tracemalloc.start()
            admin.handle_request("policy.Replace", "40-dag", f"new\n!include include/dag{levels}\n".encode())
            val_cur, val_peak = tracemalloc.get_traced_memory()
            tracemalloc.stop()

            tracemalloc.start()
            fp = FilePolicy(policy_path=pdir)
            fp_cur, fp_peak = tracemalloc.get_traced_memory()
            tracemalloc.stop()

            expected = (fanout ** levels) * 20
            print(
                f"[6C] DAG bomb ({levels} levels x {fanout} fanout x 20 rules): "
                f"disk_bytes={total_disk_bytes} expected_rules={expected} "
                f"actual_rules={len(fp.rules)} "
                f"validate_cur_kb={val_cur//1024} validate_peak_kb={val_peak//1024} "
                f"filepolicy_cur_kb={fp_cur//1024} filepolicy_peak_kb={fp_peak//1024}"
            )
    finally:
        sys.path.remove(tree)


if __name__ == "__main__":
    run_for_tree("r44")
    run_for_tree("r43")

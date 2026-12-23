#!/usr/bin/env python3
import subprocess
import sys

WAVE = "<lanes>/qubeswave"


def run_branch(branch: str) -> None:
    tree = f"{WAVE}/trees/{branch}/qubes-core-admin"
    code = "\n".join(
        [
            "import sys, time, types",
            f"sys.path.insert(0, {tree!r})",
            "import qubes.config",
            "from qubes.app import VMCollection",
            "fake_clock = [100000.0]",
            "orig_mono = time.monotonic",
            "time.monotonic = lambda: fake_clock[0]",
            "try:",
            "    fake_app = types.SimpleNamespace(fire_event=lambda *a, **kw: None, log=types.SimpleNamespace(debug=lambda *a: None))",
            "    coll = VMCollection(fake_app)",
            "    created_before_first_fail = 0",
            "    first_fail_err = None",
            "    for qid in range(1, 20000):",
            "        try:",
            "            did = coll.get_new_unused_dispid()",
            "        except LookupError as exc:",
            "            first_fail_err = str(exc)",
            "            break",
            "        vm = types.SimpleNamespace(qid=1, name=f'disp{did}', uuid=f'u-{qid}', dispid=did)",
            "        coll._dict[1] = vm",
            "        del coll[1]",
            "        created_before_first_fail += 1",
            "    for extra_did in range(1, qubes.config.max_dispid):",
            "        if extra_did not in coll._recent_dispids:",
            "            coll._recent_dispids[extra_did] = int(fake_clock[0])",
            "    fail_at_6d23h = 0",
            "    fake_clock[0] += (7 * 24 * 3600) - 60",
            "    for _ in range(20):",
            "        try:",
            "            coll.get_new_unused_dispid()",
            "        except LookupError:",
            "            fail_at_6d23h += 1",
            "    fake_clock[0] += 120",
            "    recovered_did = coll.get_new_unused_dispid()",
            f"    print(f'[{branch.upper()}_DISPID_EXHAUSTION] max_dispid={{qubes.config.max_dispid}} "
            "first_LookupError_after_cycles={created_before_first_fail} "
            "recent_blacklist_len_at_first_fail={created_before_first_fail} "
            "err={first_fail_err!r} "
            "failures_at_6d23h59m={fail_at_6d23h}/20 "
            "recovered_after_7d={recovered_did}')",
            "    assert first_fail_err is not None and fail_at_6d23h == 20 and recovered_did >= 0",
            "finally:",
            "    time.monotonic = orig_mono",
        ]
    )
    r = subprocess.run([sys.executable, "-c", code], capture_output=True, text=True)
    sys.stdout.write(r.stdout)
    if r.stderr:
        sys.stderr.write(r.stderr)
    assert r.returncode == 0, f"{branch} failed rc={r.returncode}"


def main() -> None:
    for br in ("r44", "r43"):
        run_branch(br)


if __name__ == "__main__":
    main()

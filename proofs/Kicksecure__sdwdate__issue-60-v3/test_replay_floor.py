#!/usr/bin/env python3
import os
import pathlib
import subprocess
import sys
import tempfile
import types

REPO = pathlib.Path(sys.argv[1]).resolve()
sys.path.insert(0, str(REPO / "usr/lib/python3/dist-packages"))

def run_tests():
    failures = 0
    with tempfile.TemporaryDirectory() as td:
        td_p = pathlib.Path(td)
        replay_file = td_p / "time-replay-protection-utc-unixtime"
        replay_hr = td_p / "time-replay-protection-utc-humanreadable"
        min_show = td_p / "minimum-unixtime-show"

        # Real UTC = 1765551600 (2025-12-12 15:00:00 UTC)
        # Fresh Tor consensus: valid-after = 14:00 UTC (1765548000), valid-until = 17:00 UTC (1765558800)
        real_utc = 1765551600
        valid_after_str = "2025-12-12 14:00:00"
        valid_after_ts = 1765548000
        valid_until_str = "2025-12-12 17:00:00"
        valid_until_ts = 1765558800  # 17:00:00 UTC
        old_floor = real_utc - 7200  # 13:00:00 UTC
        replay_file.write_text(str(old_floor))

        # Mock minimum-unixtime-show matching helper-scripts/usr/bin/minimum-unixtime-show (max of build floor & replay_file)
        min_show.write_text(f"""#!/bin/bash
floor=1632441600
if [ -f {str(replay_file)!r} ]; then
    v=$(cat {str(replay_file)!r})
    if [ "$v" -gt "$floor" ]; then floor="$v"; fi
fi
date --utc "+%Y-%m-%d %H:%M:%S" --date "@$floor" >&2
printf '%s\\n' "$floor"
""")
        min_show.chmod(0o755)

        # Provide lightweight sdnotify / guimessages / sanitize_string / stem mocks so real sdwdate modules import cleanly
        sdn = types.ModuleType("sdnotify")
        sdn.SystemdNotifier = lambda: type("N", (), {"notify": lambda self, m: None})()
        sys.modules["sdnotify"] = sdn

        gm = types.ModuleType("guimessages")
        gmt = types.ModuleType("guimessages.translations")
        gmt._translations = lambda p, n: type("T", (), {"gettext": lambda self, k: k})()
        sys.modules["guimessages"] = gm
        sys.modules["guimessages.translations"] = gmt

        ss = types.ModuleType("sanitize_string")
        ssl = types.ModuleType("sanitize_string.sanitize_string_lib")
        ssl.sanitize_string = lambda s: s
        sys.modules["sanitize_string"] = ss
        sys.modules["sanitize_string.sanitize_string_lib"] = ssl

        stem_mod = types.ModuleType("stem")
        stem_conn = types.ModuleType("stem.connection")
        class FakeCtrl:
            def get_info(self, key):
                if key == "consensus/valid-after":
                    return valid_after_str
                if key == "consensus/valid-until":
                    return valid_until_str
                raise KeyError(key)
            def close(self):
                pass
        stem_conn.connect = lambda: FakeCtrl()
        sys.modules["stem"] = stem_mod
        sys.modules["stem.connection"] = stem_conn

        import sdwdate.timesanitycheck as tsc
        import sdwdate.sdwdate as sdw

        # Point minimum-unixtime-show to our real helper script using replay_file
        orig_popen = tsc.subprocess.Popen
        def redir_popen(cmd, *a, **kw):
            if cmd == "/usr/bin/minimum-unixtime-show":
                cmd = str(min_show)
            return orig_popen(cmd, *a, **kw)
        tsc.subprocess.Popen = redir_popen

        sdw.sdwdate_time_replay_protection_utc_unixtime = str(replay_file)
        sdw.sdwdate_time_replay_protection_utc_humanreadable = str(replay_hr)
        sdw.LOGGER = __import__("logging").getLogger("sdwdate_test")

        # Step 1: 2 colluding onion servers report valid_until + 7h50m (+9h50m ahead of real UTC!)
        colluding_ts = valid_until_ts + (7 * 3600 + 50 * 60)
        c_status, _, _, _ = tsc.time_consensus_sanity_check(colluding_ts)
        s_status, _ = tsc.static_time_sanity_check(colluding_ts)
        assert c_status == "ok" and s_status == "sane", f"Expected grace window to accept: {c_status}, {s_status}"

        # Step 2: Simulate sdwdate jumping clock to colluding_ts and calling time_replay_protection_file_write()
        orig_time = sdw.time.time
        sdw.time.time = lambda: float(colluding_ts)
        obj = sdw.SdwdateClass.__new__(sdw.SdwdateClass)
        obj.time_replay_protection_file_write()
        sdw.time.time = orig_time

        persisted_floor = int(replay_file.read_text().strip())

        # Step 3: Next cycle (or after sys-whonix reboot): check if honest onion servers reporting real_utc + 60s are accepted!
        honest_ts = real_utc + 60
        honest_static, _ = tsc.static_time_sanity_check(honest_ts)
        honest_cons, _, _, _ = tsc.time_consensus_sanity_check(honest_ts)

        # Wait: if persisted_floor > honest_ts, static_time_sanity_check rejects EVERY honest onion server as 'slow'!
        if honest_static == "sane" and honest_cons == "ok" and persisted_floor <= valid_after_ts:
            print(f"[PASS] T1_colluding_grace_does_not_lockout_honest_servers: persisted_floor={persisted_floor} <= valid_after={valid_after_ts}, honest server accepted")
        else:
            failures += 1
            print(f"[FAIL] T1_colluding_grace_does_not_lockout_honest_servers: persisted_floor={persisted_floor} (ahead of real_utc by {persisted_floor - real_utc}s); honest server rejected with static_status={honest_static!r}")

        # T2: Regression - normal sync advances replay protection floor monotonically from 13:00 to authority-attested valid_after (14:00)
        replay_file.write_text(str(old_floor))
        sdw.time.time = lambda: float(real_utc + 120)
        obj.time_replay_protection_file_write()
        sdw.time.time = orig_time
        normal_floor = int(replay_file.read_text().strip())
        if old_floor < normal_floor <= real_utc + 120:
            print(f"[PASS] T2_regression_normal_replay_floor_advances: floor advanced {old_floor} -> {normal_floor}")
        else:
            failures += 1
            print(f"[FAIL] T2_regression_normal_replay_floor_advances: expected {valid_after_ts}, got {normal_floor}")

    print(f"TOTAL_FAILURES={failures}")
    sys.exit(0 if failures == 0 else 1)

if __name__ == "__main__":
    run_tests()

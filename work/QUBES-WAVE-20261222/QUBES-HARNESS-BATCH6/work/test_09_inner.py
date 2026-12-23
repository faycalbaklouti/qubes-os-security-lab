import os
import subprocess
import sys

def parse_mountinfo_for_target(target_path):
    matches = []
    with open("/proc/self/mountinfo") as f:
        for line in f:
            parts = line.strip().split()
            mnt_id = int(parts[0])
            parent_id = int(parts[1])
            mountpoint = parts[4]
            opts = parts[5].split(",")
            if mountpoint == target_path:
                matches.append((mnt_id, parent_id, opts))
    return matches

def main():
    rel = sys.argv[1]
    bin_path = sys.argv[2]
    scratch = sys.argv[3]

    os.makedirs(scratch, exist_ok=True)
    subprocess.check_call(["mount", "-t", "tmpfs", "tmpfs", scratch])
    subprocess.check_call(["mount", "--make-shared", scratch])

    base_mounts = parse_mountinfo_for_target(scratch)
    underlying_mnt_id = base_mounts[-1][0]

    inc_dir = os.path.join(scratch, "incoming_peer")
    os.makedirs(inc_dir, mode=0o700, exist_ok=True)

    p1 = subprocess.Popen(
        [bin_path, "0", inc_dir],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    ready_line = p1.stdout.readline().strip()
    inc_mounts = parse_mountinfo_for_target(inc_dir)
    top_bind = inc_mounts[-1] if inc_mounts else (None, None, [])
    bind_mnt_id, bind_parent_id, bind_opts = top_bind
    has_noexec = "noexec" in bind_opts
    has_nosuid = "nosuid" in bind_opts
    has_nodev = "nodev" in bind_opts

    p1.stdin.write("Q")
    p1.stdin.close()
    rc1 = p1.wait(timeout=10)
    err1 = p1.stderr.read().strip()

    print(f"[{rel}] Single call: underlying_mnt_id={underlying_mnt_id} bind_mnt_id={bind_mnt_id} "
          f"bind_opts={bind_opts} (noexec={has_noexec}, nosuid={has_nosuid}, nodev={has_nodev})")
    print(f"[{rel}] Child inside chroot: {ready_line} | rc={rc1} stderr={err1!r}")

    inc_dir2 = os.path.join(scratch, "incoming_overlap")
    os.makedirs(inc_dir2, mode=0o700, exist_ok=True)
    procs = []
    counts = []
    for k in range(1, 5):
        pk = subprocess.Popen(
            [bin_path, "0", inc_dir2],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
        )
        _ = pk.stdout.readline().strip()
        procs.append(pk)
        counts.append(len(parse_mountinfo_for_target(inc_dir2)))

    for pk in procs:
        pk.stdin.write("Q")
        pk.stdin.close()
    rcs = [pk.wait(timeout=10) for pk in procs]
    leftover = len(parse_mountinfo_for_target(inc_dir2))
    print(f"[{rel}] 4 overlapping transfers on MS_SHARED parent: mount_counts_after_1..4={counts} "
          f"exit_codes={rcs} leftover_mounts_after_exit={leftover}")

if __name__ == "__main__":
    main()

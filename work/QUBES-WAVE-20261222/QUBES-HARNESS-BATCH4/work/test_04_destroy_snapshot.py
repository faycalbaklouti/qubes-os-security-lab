#!/usr/bin/env python3
import hashlib
import os
import shutil
import subprocess
import tempfile

TREE_R44 = "<lanes>/qubeswave/trees/r44/qubes-core-admin"
TREE_R43 = "<lanes>/qubeswave/trees/r43/qubes-core-admin"

CREATE_R44 = f"{TREE_R44}/linux/system-config/create-snapshot"
DESTROY_R44 = f"{TREE_R44}/linux/system-config/destroy-snapshot"
CREATE_R43 = f"{TREE_R43}/linux/system-config/create-snapshot"
DESTROY_R43 = f"{TREE_R43}/linux/system-config/destroy-snapshot"

LOCAL_TMP_ROOT = "<lanes>/QUBES-HARNESS-BATCH4/tmp"
CHUNK1_OFFSET = 256 * 512


def sha256(path: str) -> str:
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def stat_di(path: str) -> str:
    return subprocess.check_output(
        ["stat", "--printf=%D:%i", "--", path], text=True
    ).strip()


def write_at(fd: int, offset: int, payload: bytes) -> None:
    block = payload.ljust(512, b"\x00")
    os.pwrite(fd, block, offset)
    os.fsync(fd)


def read_at(path: str, offset: int, length: int) -> bytes:
    fd = os.open(path, os.O_RDONLY)
    try:
        os.posix_fadvise(fd, offset, 4096, os.POSIX_FADV_DONTNEED)
        return os.pread(fd, length, offset)
    finally:
        os.close(fd)


def loops_for_file(path: str) -> list[str]:
    out = subprocess.check_output(["losetup", "-j", path], text=True)
    return [ln.split(":", 1)[0] for ln in out.splitlines() if ln.strip()]


def main() -> None:
    for label, p44, p43 in [
        ("create-snapshot", CREATE_R44, CREATE_R43),
        ("destroy-snapshot", DESTROY_R44, DESTROY_R43),
    ]:
        h44, h43 = sha256(p44), sha256(p43)
        print(f"Parity {label}: r44={h44[:12]} r43={h43[:12]} identical={h44 == h43}")
        assert h44 == h43

    os.makedirs(LOCAL_TMP_ROOT, exist_ok=True)
    tmp = tempfile.mkdtemp(prefix="lead04_snap_", dir=LOCAL_TMP_ROOT)
    created_dm = []
    img_files = []
    tpl_fd = -1
    try:
        tpl_root = os.path.join(tmp, "tpl-root.img")
        tpl_cow = os.path.join(tmp, "tpl-root-cow.img")
        app_a_cow = os.path.join(tmp, "appA-root-cow.img")
        app_b_cow = os.path.join(tmp, "appB-root-cow.img")
        img_files = [tpl_root, tpl_cow, app_a_cow, app_b_cow]

        for p in img_files:
            with open(p, "wb") as f:
                f.truncate(8 * 1024 * 1024)

        base_c0 = b"BASE_CHUNK0_CLEAN_EPOCH0"
        base_c1 = b"BASE_CHUNK1_CLEAN_EPOCH0"
        fd0 = os.open(tpl_root, os.O_RDWR)
        try:
            write_at(fd0, 0, base_c0)
            write_at(fd0, CHUNK1_OFFSET, base_c1)
        finally:
            os.close(fd0)

        di_base = stat_di(tpl_root)
        di_tcow = stat_di(tpl_cow)
        di_acow = stat_di(app_a_cow)
        di_bcow = stat_di(app_b_cow)

        origin_name = f"origin-{di_base}"
        inter_name = f"snapshot-{di_base}-{di_tcow}"
        leaf_a_name = f"snapshot-{di_base}-{di_tcow}-{di_acow}"
        leaf_b_name = f"snapshot-{di_base}-{di_tcow}-{di_bcow}"

        origin_dev = f"/dev/mapper/{origin_name}"
        inter_dev = f"/dev/mapper/{inter_name}"
        leaf_a_dev = f"/dev/mapper/{leaf_a_name}"
        leaf_b_dev = f"/dev/mapper/{leaf_b_name}"
        created_dm = [leaf_a_dev, leaf_b_dev, origin_dev, inter_dev]

        subprocess.run(
            ["/bin/bash", CREATE_R44, origin_name, tpl_root, tpl_cow], check=True
        )
        tpl_fd = os.open(origin_dev, os.O_RDWR)
        print(
            f"[STEP1_TPL_STARTED] origin_exists={os.path.exists(origin_dev)} "
            f"inter_cow_snap_exists={os.path.exists(inter_dev)} "
            f"tcow_loops={len(loops_for_file(tpl_cow))}"
        )
        assert os.path.exists(origin_dev) and os.path.exists(inter_dev)

        tpl_w1 = b"TPL_DIRTY_CHUNK0_BEFORE_A_STOP"
        write_at(tpl_fd, 0, tpl_w1)

        subprocess.run(
            ["/bin/bash", CREATE_R44, leaf_a_name, tpl_root, tpl_cow, app_a_cow],
            check=True,
        )
        a_c0 = read_at(leaf_a_dev, 0, len(base_c0))
        a_c1 = read_at(leaf_a_dev, CHUNK1_OFFSET, len(base_c1))
        print(
            f"[STEP2_APPVM_A_STARTED] A_sees_c0={a_c0!r} A_sees_c1={a_c1!r}"
        )
        assert a_c0 == base_c0 and a_c1 == base_c1

        subprocess.run(["/bin/bash", DESTROY_R44, leaf_a_dev], check=True)
        subprocess.run(["udevadm", "settle", "--timeout=5"], check=False)
        print(
            f"[STEP3_APPVM_A_STOPPED_WHILE_TPL_LIVE] "
            f"origin_still_open={os.path.exists(origin_dev)} "
            f"leaf_A_exists={os.path.exists(leaf_a_dev)} "
            f"inter_cow_snap_exists={os.path.exists(inter_dev)} "
            f"leaked_tcow_loops={len(loops_for_file(tpl_cow))}"
        )
        assert os.path.exists(origin_dev)
        assert not os.path.exists(leaf_a_dev)
        assert not os.path.exists(inter_dev)

        tpl_w2 = b"TPL_LIVE_CHUNK1_AFTER_A_STOP_LEAKED"
        write_at(tpl_fd, CHUNK1_OFFSET, tpl_w2)

        subprocess.run(
            ["/bin/bash", CREATE_R44, leaf_b_name, tpl_root, tpl_cow, app_b_cow],
            check=True,
        )
        b_c0 = read_at(leaf_b_dev, 0, len(base_c0))
        b_c1 = read_at(leaf_b_dev, CHUNK1_OFFSET, len(tpl_w2))
        print(
            f"[STEP4_PEER_APPVM_B_STARTED_TORN_SNAPSHOT] "
            f"B_chunk0={b_c0!r} (epoch0_from_stale_cow={b_c0 == base_c0}) "
            f"B_chunk1={b_c1!r} (leaked_live_tpl_write={b_c1 == tpl_w2})"
        )
        assert b_c0 == base_c0 and b_c1 == tpl_w2

        subprocess.run(["/bin/bash", DESTROY_R44, leaf_b_dev], check=True)
        os.close(tpl_fd)
        tpl_fd = -1
        subprocess.run(["/bin/bash", DESTROY_R44, origin_dev], check=True)
        leaked_after_tpl_stop = loops_for_file(tpl_cow)
        print(
            f"[STEP5_AFTER_TPL_STOPPED] leaked_tcow_loops={len(leaked_after_tpl_stop)} "
            f"devices={leaked_after_tpl_stop}"
        )
        assert len(leaked_after_tpl_stop) >= 1
    finally:
        if tpl_fd >= 0:
            os.close(tpl_fd)
        for dm in created_dm:
            if os.path.exists(dm):
                subprocess.run(["dmsetup", "remove", "--retry", "--", dm], check=False)
        for img in img_files:
            if os.path.exists(img):
                for ldev in loops_for_file(img):
                    subprocess.run(["losetup", "-d", ldev], check=False)
        subprocess.run(["udevadm", "settle", "--timeout=5"], check=False)
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    main()

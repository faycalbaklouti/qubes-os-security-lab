import logging, os, subprocess, sys, tempfile
from pathlib import Path, PurePosixPath
from types import SimpleNamespace

boot_id = Path("/proc/sys/kernel/random/boot_id").read_text().strip()
print(f"host={os.uname().nodename} boot_id={boot_id}")
print("podman:", subprocess.check_output(["podman", "--version"], text=True).strip())

def run_podman_check(label, tree):
    for mod in list(sys.modules):
        if mod == "qubesbuilder" or mod.startswith("qubesbuilder."):
            del sys.modules[mod]
    sys.path.insert(0, str(tree))
    from qubesbuilder.executors import ExecutorError
    from qubesbuilder.executors.container import ContainerExecutor
    from qubesbuilder.component import QubesComponent

    print(f"\n=== [{label}] ({tree}) ===")
    with tempfile.TemporaryDirectory() as td_s:
        td = Path(td_s)
        secret = td / "host_secret.yml"
        secret.write_text("secret_key: HOST_SECRET_VALUE\n")
        dst = td / "sources"
        dst.mkdir()

        cid = subprocess.check_output([
            "podman", "create", "registry.fedoraproject.org/fedora:41",
            "bash", "-c",
            f"mkdir -p /builder/comp-sym && echo 1.0 > /builder/comp-sym/version && ln -s {secret} /builder/comp-sym/.qubesbuilder"
        ], text=True).strip()
        try:
            subprocess.check_call(["podman", "start", "--attach", cid], stdout=subprocess.DEVNULL)
            ex = object.__new__(ContainerExecutor)
            ex._container_client = "podman"
            ex.container = SimpleNamespace(id=cid)
            ex.log = logging.getLogger("test")
            err = None
            try:
                ex.copy_out(PurePosixPath("/builder/comp-sym"), dst)
            except ExecutorError as e:
                err = str(e)
        finally:
            subprocess.call(["podman", "rm", "-f", cid], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

        sym_exists = (dst / "comp-sym/.qubesbuilder").is_symlink()
        leaked = None
        if (dst / "comp-sym").exists():
            try:
                leaked = QubesComponent(dst / "comp-sym").get_parameters()
            except Exception as e:
                leaked = f"err:{e}"
        print(f"  [escaping symlink] err={err!r} sym_copied={sym_exists} leaked_params={leaked!r}")

        reg_dst = td / "reg"
        (reg_dst / "good").mkdir(parents=True)
        (reg_dst / "good/stale.txt").write_text("stale\n")
        cid2 = subprocess.check_output([
            "podman", "create", "registry.fedoraproject.org/fedora:41",
            "bash", "-c",
            "mkdir -p /builder/good/sub && echo 2.0 > /builder/good/version && echo hi > /builder/good/sub/a.txt && ln -s a.txt /builder/good/sub/b.txt && echo single > /builder/out.txt"
        ], text=True).strip()
        try:
            subprocess.check_call(["podman", "start", "--attach", cid2], stdout=subprocess.DEVNULL)
            ex = object.__new__(ContainerExecutor)
            ex._container_client = "podman"
            ex.container = SimpleNamespace(id=cid2)
            ex.log = logging.getLogger("test")
            ex.copy_out(PurePosixPath("/builder/good"), reg_dst)
            ex.copy_out(PurePosixPath("/builder/out.txt"), reg_dst)
        finally:
            subprocess.call(["podman", "rm", "-f", cid2], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        rel_ok = (reg_dst / "good/sub/b.txt").is_symlink() and (reg_dst / "good/sub/b.txt").read_text().strip() == "hi"
        stale_gone = not (reg_dst / "good/stale.txt").exists()
        file_ok = (reg_dst / "out.txt").read_text().strip() == "single"
        print(f"  [regression] internal_symlink_ok={rel_ok} stale_file_removed={stale_gone} single_file_ok={file_ok}")
    sys.path.pop(0)

run_podman_check("before-stock", Path("/srv/qubes-lab/runs/completion-20261212/EXP-U13-ver/tar/stock"))
run_podman_check("after-fixed", Path("/srv/qubes-lab/runs/completion-20261212/EXP-U13-ver/tar/fixed"))

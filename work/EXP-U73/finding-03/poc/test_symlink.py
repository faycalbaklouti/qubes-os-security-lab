import os, subprocess, tempfile, shutil

print("fs.protected_symlinks =", open("/proc/sys/fs/protected_symlinks").read().strip())
print("fs.protected_regular  =", open("/proc/sys/fs/protected_regular").read().strip())

base = tempfile.mkdtemp(prefix="exp-u73-dcd-")
os.chmod(base, 0o755)
try:
    for mode, label in [(0o777, "0777_nonsticky"), (0o1777, "1777_sticky")]:
        d = os.path.join(base, label)
        os.mkdir(d)
        os.chmod(d, mode)
        target = os.path.join(base, f"victim_{label}.txt")
        with open(target, "w") as f:
            f.write("ORIGINAL" + chr(10))
        link = os.path.join(d, "bl_pct")
        r = subprocess.run(["su", "-s", "/bin/sh", "nobody", "-c", f"ln -s {target} {link}"], capture_output=True, text=True)
        try:
            with open(link, "w") as f:
                f.write("50" + chr(10))
            followed = True
        except PermissionError:
            followed = False
        content = open(target).read().strip()
        print(f"dir={label}: ln_rc={r.returncode} victim_write_followed_symlink={followed} victim_file_now={content!r}")
finally:
    shutil.rmtree(base, ignore_errors=True)

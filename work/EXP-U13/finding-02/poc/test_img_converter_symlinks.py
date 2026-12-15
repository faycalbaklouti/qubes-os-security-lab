#!/usr/bin/env python3
"""
Defensive reproducer & regression suite for EXP-U13-01:
QubesOS/qubes-app-linux-img-converter symlink/directory-symlink clobbering
and failed-conversion input loss.
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

BASE = Path("/srv/qubes-lab/runs/completion-20261212/EXP-U13")
IMGCONV_LIB = BASE / "src/qubes-linux-utils/imgconverter"


def make_env_and_shims(tree: Path, work: Path, imgconv_lib: Path):
    """Set up a realistic qrexec-client-vm + zenity stand-in driving real
    qubes.GetImageRGBA (real GraphicsMagick `gm`) and real `qimg-convert-client`."""
    bin_dir = work / "bin"
    qubes_lib = work / "usr_lib_qubes"
    bin_dir.mkdir()
    qubes_lib.mkdir()

    # Copy target tree scripts into usr_lib_qubes and rewrite /usr/lib/qubes -> qubes_lib
    for name in ("qimg-convert-client", "qvm-convert-img", "qvm-convert-img.gnome"):
        txt = (tree / name).read_text()
        txt = txt.replace("/usr/lib/qubes", str(qubes_lib))
        if name == "qimg-convert-client":
            txt = txt.replace("#!/usr/bin/python3 -O", f"#!{sys.executable} -O")
        dst = qubes_lib / name
        dst.write_text(txt)
        dst.chmod(0o755)

    # Real qubes.GetImageRGBA server logic using real GraphicsMagick `gm`
    rgba_srv = qubes_lib / "qubes.GetImageRGBA"
    rgba_srv.write_text("""#!/bin/sh
set -e
read -r filename
tmpfile=$(mktemp)
trap 'rm -f "$tmpfile"' EXIT
cat > "$tmpfile"
if [ "${filename%:*}" != "-" ] && [ "$filename" != "-" ]; then
    spec="${filename%:*}:${tmpfile}"
else
    spec="$tmpfile"
fi
set -- $(gm identify -format '%w %h' "$spec")
w="$1"
h="$2"
[ -n "$w" ] && [ -n "$h" ]
echo "$w $h"
gm convert -depth 8 -size "${w}x${h}" "$spec" rgba:-
""")
    rgba_srv.chmod(0o755)

    # Local stand-in for qrexec-client-vm connecting client stdin/stdout to qubes.GetImageRGBA
    qrexec_shim = qubes_lib / "qrexec-client-vm"
    qrexec_shim.write_text(f"""#!{sys.executable}
import os, subprocess, sys
# argv: target service client_prog [client_args...]
target = sys.argv[1]
service = sys.argv[2]
client_cmd = sys.argv[3:]
srv_cmd = [str({str(rgba_srv)!r})]

c2s_r, c2s_w = os.pipe()
s2c_r, s2c_w = os.pipe()
saved_out = os.dup(1)
env = dict(os.environ, SAVED_FD_1=str(saved_out))

srv = subprocess.Popen(srv_cmd, stdin=c2s_r, stdout=s2c_w, close_fds=True)
os.close(c2s_r)
os.close(s2c_w)

cli = subprocess.Popen(client_cmd, stdin=s2c_r, stdout=c2s_w, env=env, pass_fds=(saved_out,))
os.close(s2c_r)
os.close(c2s_w)
os.close(saved_out)

cli_rc = cli.wait()
srv.wait()
sys.exit(cli_rc)
""")
    qrexec_shim.chmod(0o755)

    # Headless zenity --progress stand-in (consumes stdin until EOF, exits 0 like zenity --auto-close)
    zenity = bin_dir / "zenity"
    zenity.write_text("""#!/bin/sh
cat >/dev/null
exit 0
""")
    zenity.chmod(0o755)

    env = dict(os.environ)
    env["PATH"] = f"{bin_dir}:{env.get('PATH', '/usr/bin:/bin')}"
    env["PYTHONPATH"] = f"{imgconv_lib}:{env.get('PYTHONPATH', '')}"
    return qubes_lib, env


def make_valid_png(path: Path):
    subprocess.check_call(
        ["gm", "convert", "-size", "4x4", "xc:red", str(path)],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--tree", type=Path, required=True)
    ap.add_argument("--imgconv-lib", type=Path, default=IMGCONV_LIB)
    args = ap.parse_args()

    failures = []
    with tempfile.TemporaryDirectory() as td:
        work = Path(td)
        qubes_lib, env = make_env_and_shims(args.tree, work, args.imgconv_lib)

        # Case 1: qvm-convert-img.gnome with <file>-untrusted symlink to victim directory
        untrusted_dir1 = work / "case1_incoming"
        victim_dir1 = work / "case1_documents"
        untrusted_dir1.mkdir()
        victim_dir1.mkdir()
        victim_photo = victim_dir1 / "photo.png"
        victim_photo.write_bytes(b"TRUSTED_USER_DOCUMENT_BYTES")
        atk_payload = untrusted_dir1 / "photo.png"
        atk_payload.write_bytes(b"UNSANITIZED_ATTACKER_PAYLOAD_BYTES")
        os.symlink(victim_dir1, untrusted_dir1 / "photo.png-untrusted")

        res1 = subprocess.run(
            [str(qubes_lib / "qvm-convert-img.gnome"), str(atk_payload)],
            env=env,
            capture_output=True,
            text=True,
        )
        clobbered1 = victim_photo.read_bytes() != b"TRUSTED_USER_DOCUMENT_BYTES"
        print(
            f"[Case 1: <img_name>-untrusted dir-symlink] rc={res1.returncode} "
            f"victim_overwritten_with_unsanitized={clobbered1}"
        )
        if clobbered1 or res1.returncode == 0:
            failures.append("Case 1")

        # Case 2: qvm-convert-img (and qimg-convert-client) with destination symlink -> canary file
        untrusted_dir2 = work / "case2_incoming"
        untrusted_dir2.mkdir()
        canary2 = work / "case2_bashrc_canary"
        canary2.write_bytes(b"ORIGINAL_USER_BASHRC\n")
        src2 = untrusted_dir2 / "input.png"
        make_valid_png(src2)
        dst2 = untrusted_dir2 / "trusted.png"
        os.symlink(canary2, dst2)

        res2 = subprocess.run(
            [str(qubes_lib / "qvm-convert-img"), str(src2), str(dst2)],
            env=env,
            capture_output=True,
            text=True,
        )
        clobbered2 = canary2.read_bytes() != b"ORIGINAL_USER_BASHRC\n"
        print(
            f"[Case 2: destination symlink overwrite] rc={res2.returncode} "
            f"canary_overwritten={clobbered2}"
        )
        if clobbered2 or res2.returncode == 0:
            failures.append("Case 2")

        # Case 3: symlink input file in qvm-convert-img.gnome / qvm-convert-img
        untrusted_dir3 = work / "case3_incoming"
        untrusted_dir3.mkdir()
        secret3 = work / "case3_secret.png"
        make_valid_png(secret3)
        orig_secret_bytes = secret3.read_bytes()
        sym_in3 = untrusted_dir3 / "invoice.png"
        os.symlink(secret3, sym_in3)

        res3 = subprocess.run(
            [str(qubes_lib / "qvm-convert-img.gnome"), str(sym_in3)],
            env=env,
            capture_output=True,
            text=True,
        )
        followed3 = not sym_in3.is_symlink() or (untrusted_dir3 / "invoice.png-untrusted").exists()
        print(
            f"[Case 3: symlink input accepted] rc={res3.returncode} "
            f"symlink_processed_or_renamed={followed3}"
        )
        if followed3 or res3.returncode == 0:
            failures.append("Case 3")

        # Case 4: failed conversion in qvm-convert-img.gnome (corrupt image -> DispVM fails)
        untrusted_dir4 = work / "case4_incoming"
        untrusted_dir4.mkdir()
        bad_img4 = untrusted_dir4 / "corrupt.png"
        bad_img4.write_bytes(b"NOT_AN_IMAGE_AT_ALL")
        res4 = subprocess.run(
            [str(qubes_lib / "qvm-convert-img.gnome"), str(bad_img4)],
            env=env,
            capture_output=True,
            text=True,
        )
        input_preserved4 = bad_img4.is_file() and bad_img4.read_bytes() == b"NOT_AN_IMAGE_AT_ALL"
        print(
            f"[Case 4: failed conversion recovery] rc={res4.returncode} "
            f"original_file_preserved={input_preserved4}"
        )
        if res4.returncode == 0 or not input_preserved4:
            failures.append("Case 4")

        # Case 5 (Regression): valid PNG in-place via qvm-convert-img.gnome & valid PNG->JPEG via qvm-convert-img
        reg_dir = work / "case5_regression"
        reg_dir.mkdir()
        good_in = reg_dir / "good.png"
        make_valid_png(good_in)
        res5a = subprocess.run(
            [str(qubes_lib / "qvm-convert-img.gnome"), str(good_in)],
            env=env,
            capture_output=True,
            text=True,
        )
        id5a = subprocess.check_output(["gm", "identify", "-format", "%w %h %m", str(good_in)], text=True).strip()
        backup_exists = (reg_dir / "good.png-untrusted").is_file()

        out_jpg = reg_dir / "converted.jpg"
        res5b = subprocess.run(
            [str(qubes_lib / "qvm-convert-img"), str(good_in), str(out_jpg)],
            env=env,
            capture_output=True,
            text=True,
        )
        id5b = subprocess.check_output(["gm", "identify", "-format", "%w %h %m", str(out_jpg)], text=True).strip()
        reg_ok = (
            res5a.returncode == 0
            and id5a == "4 4 PNG"
            and backup_exists
            and res5b.returncode == 0
            and id5b == "4 4 JPEG"
        )
        print(
            f"[Case 5: regression PNG + JPEG] rc_gnome={res5a.returncode} id_png={id5a!r} "
            f"backup_kept={backup_exists} rc_cli={res5b.returncode} id_jpg={id5b!r} PASS={reg_ok}"
        )
        if not reg_ok:
            failures.append("Case 5 (regression)")

    if failures:
        print(f"OVERALL: FAIL ({', '.join(failures)})")
        sys.exit(1)
    print("OVERALL: PASS (all 4 attack/failure cases blocked & regression clean)")


if __name__ == "__main__":
    main()

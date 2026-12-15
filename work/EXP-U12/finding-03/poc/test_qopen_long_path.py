#!/usr/bin/env python3
import glob
import os
import pathlib
import subprocess
import sys
import tempfile

qopen_bin = pathlib.Path(sys.argv[1]).resolve()
mode = sys.argv[2]  # "pre" or "post"

with tempfile.TemporaryDirectory(prefix="u12-f03-") as td:
    base = pathlib.Path(td)
    # Create a writable ancestor dir whose path exceeds 248 bytes before reaching a read-only leaf dir
    pad_len = max(10, 246 - len(str(base)))
    long_parent = base / ("a" * pad_len)
    ro_leaf = long_parent / "readonly_sub"
    ro_leaf.mkdir(parents=True)
    target = ro_leaf / "document.txt"
    target.write_text("ORIGINAL\n")
    ro_leaf.chmod(0o555)

    try:
        assert len(str(target)) > 255, len(str(target))
        # Mock zenity so gui_fatal / gui_nonfatal do not block on X11
        bin_dir = base / "bin"
        bin_dir.mkdir()
        zenity_log = base / "zenity.log"
        mock_zenity = bin_dir / "zenity"
        mock_zenity.write_text(f"#!/bin/sh\nprintf '%s\\n' \"$*\" >> {zenity_log}\nexit 0\n")
        mock_zenity.chmod(0o755)

        before_tmp = set(glob.glob("/tmp/file_edited_in_dvm.*"))
        env = {**os.environ, "PATH": f"{bin_dir}:" + os.environ.get("PATH", "/usr/bin:/bin")}
        proc = subprocess.run(
            [str(qopen_bin), str(target)],
            input=b"EDITED_IN_DVM\n",
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            env=env,
        )
        after_tmp = set(glob.glob("/tmp/file_edited_in_dvm.*")) - before_tmp
        leaked_in_base = [p.name for p in base.iterdir() if p.name not in (long_parent.name, "bin", "zenity.log")]
        leaked_in_long = [p.name for p in long_parent.iterdir() if p.name != "readonly_sub"]

        saved_fallback = False
        for p in after_tmp:
            if pathlib.Path(p).read_bytes() == b"EDITED_IN_DVM\n":
                saved_fallback = True
            os.unlink(p)

        print(f"[{mode}] rc={proc.returncode} saved_to_tmp_fallback={saved_fallback} leaked_base={leaked_in_base} leaked_long={leaked_in_long}")
        if zenity_log.exists():
            print(f"[{mode}] dialog={zenity_log.read_text().strip()}")

        if mode == "pre":
            assert proc.returncode != 0 and not saved_fallback and (leaked_in_base or leaked_in_long), \
                "Expected pre-fix truncation to fail rename, skip /tmp fallback, and leak temp file"
        else:
            assert proc.returncode == 0 and saved_fallback and not leaked_in_base and not leaked_in_long, \
                "Expected post-fix to fall back to /tmp/file_edited_in_dvm.* with zero leaked files"

            # Also test writable deep directory + >248-byte UTF-8 filename
            rw_leaf = long_parent / "writable_sub"
            rw_leaf.mkdir()
            utf8_name = ("b" * 247) + "\u00e9" + ".txt"  # 253 bytes UTF-8, byte 248 splits 2-byte 'é'
            rw_target = rw_leaf / utf8_name
            rw_target.write_text("BEFORE\n")
            proc2 = subprocess.run(
                [str(qopen_bin), str(rw_target)],
                input=b"AFTER_UTF8_EDIT\n",
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                env=env,
            )
            assert proc2.returncode == 0
            assert rw_target.read_bytes() == b"AFTER_UTF8_EDIT\n"
            assert list(rw_leaf.iterdir()) == [rw_target]
            print(f"[{mode}] deep_utf8_in_place_edit=PASS")
    finally:
        ro_leaf.chmod(0o755)

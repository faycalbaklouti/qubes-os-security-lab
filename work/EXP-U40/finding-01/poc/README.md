# finding-01 proof files

| File | What |
|---|---|
| `uni.py` | loads the installed `libqubes-pure.so.0`, asks `qubes_pure_code_point_safe_for_display()` about every code point 0..0x10FFFF and validates a few file names; prints JSON |
| `live-fedora-44-xfce.uni.json`, `live-debian-13-xfce.uni.json` | `uni.py` run inside the two templates in the nested lab (dom0 boot_id 886f147c-9531-40e7-b432-b67147a3ed14, KSM on at L0) |
| `live-copy-perf2bm.log` | bare-metal `perf2bm` (Qubes OS 4.3.2, KSM off): Fedora and Debian 13 senders copying `u40-plain.txt` and three Unicode 16 names to Fedora and Debian 13 receivers, with the sender's `qubes-fs-tree-check` exit code; then the Debian 13 sender with `libqubes-pure0` from `main` without and with the patch, copying to Fedora |
| `repo-debian-12-libqubes-pure0_4.3.19+deb12u1.uni.json` | `uni.py` on the Debian 12 library downloaded from `deb.qubes-os.org/r4.3/vm` (bookworm) |
| `unicode-debian-only-codepoints.txt` | the 640 code points only the Debian 13 library accepts, named with Python 3.14 (Unicode 16.0.0) |
| `build-and-enumerate.sh` | container script: `git archive <ref>`, `mk-build-deps`, `dpkg-buildpackage -b`, extract `libqubes-pure0`, run `uni.py` on it |
| `uni-stock.json`, `uni-fixed.json`, `uni-reverted.json`, `run-*.out`, `build-*-excerpt.txt`, `arms.txt` | the three arms (tag v4.3.19, main + patch, main) in a Debian trixie container with the Qubes R4.3 repository |
| `check-fixed.log`, `check-stock.log` | upstream `make -C qrexec-lib check` (`validator-test`) in the fixed and stock build trees |

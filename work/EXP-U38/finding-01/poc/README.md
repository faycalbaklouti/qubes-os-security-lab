# How to reproduce finding-01

All inputs are benign test images or upstream's own public regression inputs. Nothing here goes beyond what Qt's test suite already contains.

## 1. Container with dom0's builds (aws2, podman)

```
cd evidence/container
podman build -t exp-u38-f41 -f Containerfile .
podman run --rm --network=none -v "$PWD":/work:Z exp-u38-f41 bash /work/run_tests.sh      # Qt SVG and Pango inputs
podman run --rm --network=none -v "$PWD":/work:Z exp-u38-f41 bash -c 'cd /work; export QT_QPA_PLATFORM=offscreen; for m in direct label-control label; do python3 qt_pdf_tests.py $m; done'
```

Expected: `qt-label-cve-2025-10729-valgrind` exits 99 with "Invalid read" and "Invalid write" lines; the CVE-2025-10728 and CVE-2026-6210 runs exit 139 (SIGSEGV); the benign SVG and PDF runs exit 0 and the label grows (105x34 to 123x94 for SVG, to 144x89 for PDF); `auto-detected format pdf`.

## 2. Live in a Qubes 4.3.2 dom0 (throwaway qube, nothing changed globally)

Copy `evidence/live/` to `/root/e2e/EXP-U38/live/` in dom0, then:

```
bash run_transport_check.sh         # benign PDF and SVG: QLabel grows
bash run_upstream_input_check.sh    # benign control exit 0; CVE-2026-6210 input: child exit -11
```

Each script creates `e2e-exp-u38-upd` (AppVM on debian-13-xfce, 500 MB, no network), puts a stand-in `qubes.TemplateSearch` into `/usr/local/etc/qubes-rpc/`, runs `qvm-template --updatevm e2e-exp-u38-upd info --machine-readable-json ...` exactly as qvm-template-gui does (plus `--updatevm`), renders each entry with the installed `qubesmanager.qvm_template_gui.Template` in a QLabel, then removes the qube.

## 3. After the fix

Apply `patch/qubes-manager-*-qvm_template_gui-hunk.diff` (with the `utils.py` helper from the same tracker patch) and rerun step 2: the description shows as text, the label does not grow, and the CVE-2026-6210 entry no longer crashes. That before/after run belongs in the PR lane; it was not done here.

TITLE: Template Manager decodes SVG and PDF images from the UpdateVM in dom0 [sec:mid]

### Qubes OS release

Qubes OS 4.3.2 (qubes-manager 4.3.25-1, qt6-qtsvg and qt6-qtpdf 6.8.3-1); same code on `main`.

### Brief summary

Template Manager shows each template's description, which comes unchecked from the UpdateVM, as Qt rich text. An SVG or PDF image embedded as a `data:` URL is decoded in dom0 when the user selects the template. The decoders are Qt SVG and Qt PDF (PDFium) 6.8.3, whose published memory-safety bugs Fedora 41, now end-of-life, won't fix.

Security grounds: a compromised UpdateVM (sys-firewall by default), which Qubes treats as untrusted, controls that description, and so the images dom0's GUI session decodes; the user only has to select the template, as when installing one. Shown in a Qubes OS 4.3.2 dom0: Qt's public CVE-2026-6210 regression input, sent through the real `qvm-template` call, killed the rendering process with SIGSEGV.

### Steps to reproduce

1. Copy `evidence/live/` from the [proof folder](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/main/proofs/dom0-fedora41-third-party-fix-gaps) to `/root/test/live/` in dom0.
2. In dom0: `cd /root/test/live && bash run_upstream_input_check.sh`

The script gives a new qube without network, `test-updatevm`, a stand-in `qubes.TemplateSearch` offering a benign SVG and Qt's CVE-2026-6210 regression input. It renders each description as `template_selected()` does, then removes the qube.

### Expected behavior

The description shows as text; dom0 decodes no image.

### Actual behavior

The benign SVG is rendered, and the CVE-2026-6210 input kills the rendering process with signal 11:

```
qvm-template exit 0
entry test-control-svg description chars 208
  child exit 0 (negative = killed by that signal) | QLabel sizeHint 219 251
entry test-qtsvg-cve-2026-6210 description chars 156
  child exit -11 (negative = killed by that signal) | 
```

### Additional information

The description goes into the label unescaped ([`qvm_template_gui.py` line 214](https://github.com/QubesOS/qubes-manager/blob/55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b/qubesmanager/qvm_template_gui.py#L214)); `qvm-template` already limits the other fields. Escaping it with `html.escape()` closes the path for every decoder (proof folder, `existing-fix/`). With dom0's builds in a container, valgrind shows invalid writes for CVE-2025-10729's input. No code execution was attempted; the full Template Manager window wasn't started.

<details><summary>Observed trace: Qubes OS 4.3.2 dom0, run_upstream_input_check.sh (global UpdateVM unchanged)</summary>

```
qubes-manager-4.3.25-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qt6-qtbase-gui-6.8.3-2.fc41.x86_64
qt6-qtsvg-6.8.3-1.fc41.x86_64
python3-pyqt6-6.8.1-1.fc41.x86_64
global updatevm (unchanged): sys-firewall
service in test-updatevm:
08faad8270996472c4a26af01fbad7aadddbae2e9010562c3e3488286db38c26  /usr/local/etc/qubes-rpc/qubes.TemplateSearch

$ python3 live_template_upstream_input_dom0.py test-updatevm
$ qvm-template --updatevm test-updatevm info --machine-readable-json --installed --available --upgrades --extras
qvm-template exit 0
entry test-control-svg description chars 208
  child exit 0 (negative = killed by that signal) | QLabel sizeHint 219 251
entry test-qtsvg-cve-2026-6210 description chars 156
  child exit -11 (negative = killed by that signal) | 
exit=0
removed: 0 qubes named test-updatevm remain; global updatevm: sys-firewall
```

</details>

Written with AI assistance.

In the ranked table, row 06, the second half of the finding text becomes:

> (b) `qvm_template_gui.py:618` calls strict UTF-8 `.decode()`, so `qvm-template-gui` crashes on non-UTF-8 or chunk-split multi-byte output. The updater page decodes the same way, but qubes can't reach it with such bytes.

In the detailed Finding 06, the first sentence of item 2 becomes:

> `qubes-desktop-linux-manager/qui/updater/progress_page.py`: the updater page decodes its input as strict UTF-8. Qubes can't reach it with a non-UTF-8 byte, because `qubes-vm-update` keeps only printable ASCII from qubes and `qubes-dom0-update` turns bytes above 0x7E from the UpdateVM into `_`. Only the output of dom0's own commands could stop the updater here, as a live check on 4.3.26 and `main` showed on 15 December 2026.

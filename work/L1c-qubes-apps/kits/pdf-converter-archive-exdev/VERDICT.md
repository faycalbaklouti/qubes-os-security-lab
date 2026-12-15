# qubes-app-linux-pdf-converter: archiving the original fails across filesystems

Recommendation: SUBMIT (issue + PR). `[low priority]` tag: yes (functional, workaround exists: copy the
PDF into the home directory first, or use `--in-place`).

## Facts
- Upstream main 7ea66b6b668d1005ca8bac66e4110803795a97ef (v2.2.2, 2026-12-10). Only test/version
  commits since the audit base 655ef2e; bug present.
- `qubespdfconverter/client.py` `Job._archive()`: `self.path.rename(Path(archive, self.path.name))`.
  Introduced 7243999 (2020-05-19), shipped since R4.1. The trusted output already uses `shutil.move`.
- Who is affected: anyone converting a PDF that lives on a different filesystem than
  `~/QubesUntrustedPDFs` (USB drive mounted in the qube, a tmpfs `/tmp`, a separate data volume) via the
  CLI or the file-manager action, unless `--in-place` is used. Default component (installed by default).
- No security impact: the trusted PDF is written correctly; the effect is a false failure report and the
  untrusted original left next to the trusted file.
- Duplicates: none found in qubes-issues ("cross-device link", QubesUntrustedPDFs, archive) or in the
  repo's PRs (#37-#66, open #59 is docs only).

## Evidence (tier: container harness with the real client and real server; not live)
- `tests/pdf-exdev-e2e.sh`: Fedora 44 container (poppler-utils 26.01.0, GraphicsMagick 1.3.45,
  Python 3.14.10), PDF on a tmpfs mount, HOME on the overlay root, `qrexec-client-vm` replaced by a
  script that runs `qubespdfconverter.server` locally.
- `logs/pre-fix.log`: `[Errno 18] Invalid cross-device link`, `Total Sanitized Files: 0/1`, exit 1,
  original not archived; new unit test errors with EXDEV.
- `logs/post-fix.log`: 1/1, exit 0, original in `~/QubesUntrustedPDFs`; full suite 96/96 OK as uid 1000.
  (As root, `test_005_unreadable_directory_raises_badpath` fails on unmodified main too:
  `logs/baseline-main-unittest.log`.)
- Not done: live Qubes run (lab dom0 transport timed out during this pass).

## Patch
`patch/0001-client-archive-originals-stored-on-another-filesystem.patch` on 7ea66b6: 1-line fix +
1 unit test. Merges cleanly with the pages-metadata kit's patch.

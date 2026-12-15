Tested as an RPM (v4.3.26 plus this commit) on a fresh R4.3.2 Btrfs install: it fixes QubesOS/qubes-issues#7000, where attaching a stale `dom0:loopN` gave another qube a different qube's private volume. The nine dom0 list tests of QubesOS/qubes-core-admin#805 pass once `test_003_list_loop_detached` runs `udevadm settle` after `losetup -d`; as written it fails with or without a fix. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7654c78dcdf4641ee0ab8de0b42c50889c921613/proofs/QubesOS__qubes-core-admin-linux__7000-stale-loop-export/README.md

Written with AI assistance.

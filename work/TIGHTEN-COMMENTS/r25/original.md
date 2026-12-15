I tested this as an RPM (v4.3.26 plus this commit) on a fresh R4.3.2 Btrfs install in a nested VM, and it fixes QubesOS/qubes-issues#7000. Without it the next qube that starts takes the freed loop number, and attaching the stale `dom0:loopN` gave another qube that qube's private volume. The nine dom0 list tests of QubesOS/qubes-core-admin#805 pass with it once `test_003_list_loop_detached` runs `udevadm settle` after `losetup -d`; as written, that test failed here with and without a fix. I ran each test alone in dom0, not under the project's test runner.

Logs and builds: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7654c78dcdf4641ee0ab8de0b42c50889c921613/proofs/QubesOS__qubes-core-admin-linux__7000-stale-loop-export/README.md

Written with AI assistance.
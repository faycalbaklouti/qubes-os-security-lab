This fixes QubesOS/qubes-issues#7000 in my test. I built v4.3.26 plus this commit as an RPM and tested it on a fresh R4.3.2 Btrfs install in a KVM virtual machine. Without the commit, detached loop devices stayed in `qvm-block`, and the next qube I started reused their loop numbers for its volumes. One stale `dom0:loopN` entry then matched the loop device of that qube's private volume. When I attached that entry from dom0 to a second qube, the second qube could read the volume.

I changed one test in my local copy of the tests from QubesOS/qubes-core-admin#805, `test_003_list_loop_detached`. In my copy, it ran `udevadm settle` after `losetup -d`. Then all nine dom0 list tests passed with this commit installed. The unchanged test failed here both with and without the commit. I ran each test alone in dom0, not under the project's test runner.

[Logs and builds](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7654c78dcdf4641ee0ab8de0b42c50889c921613/proofs/QubesOS__qubes-core-admin-linux__7000-stale-loop-export/README.md)

Written with AI assistance (tests by Claude Fable 5.2 and Gemini 4 Neon, text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2).

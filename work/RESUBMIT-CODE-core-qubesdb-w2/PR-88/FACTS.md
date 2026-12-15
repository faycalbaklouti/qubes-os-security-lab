# PR 88: internal evidence record

- Symptom and scope: writes from a qube increase the memory used by its
  own dom0 QubesDB daemon. The recorded test used root in the qube.
- Cause: the base store has no per-qube limit on retained entries or
  value bytes. Output waiting for a reader is separate state.
- Existing change: count VM-owned entries and values in dom0, exempt
  dom0 writes, pause input at a queue threshold and change Xen I/O mode.
  The exemption leaves room for configuration updates from dom0.
- [December 12 proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8e1d88f9d2a54334c102e1953c4a43aae2e9777f/proofs/QubesOS__qubes-core-qubesdb__88/README.md):
  bare-metal Qubes OS 4.3.2, Xen 4.19.6, Fedora 44 qubes, KSM off.
  The base retained 40,000 entries at 124,000 KiB RSS. The PR retained
  5,592 at 19,040 KiB RSS. The qube still reported success and kept all
  40,000 entries. Writes from dom0, removal, watches, restart and shutdown
  worked on both builds.
- Limits: this run reached the value-byte limit. It did not isolate the
  entry limit, exercise a stalled reader or establish system-wide impact.
  No new test run. Do not claim this resolves
  [issue 7269](https://github.com/QubesOS/qubes-issues/issues/7269).

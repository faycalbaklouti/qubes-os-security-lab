# PR 89: internal evidence record

- Symptom and scope: daemon cleanup on failed reconnect and destruction.
  The saved run showed no user-visible difference in normal operation.
- Cause: channel setup can fail after buffer allocation. The base database
  destructor leaves its watch list allocated. Value allocation and memory
  clearing are independent concerns.
- Existing change: reset the connection state and release the buffer on
  setup failure, free watches, check allocation before copying and erase
  data on release. The reconnect state belongs together because the next
  connection must start without the previous channel's state.
- [December 12 proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/face0ce4e0fd16352bf29a9b949bbc4958190011/proofs/QubesOS__qubes-core-qubesdb__89/README.md):
  bare-metal Qubes OS 4.3.2, Xen 4.19.6, Fedora 44 qubes, KSM off.
  Both builds passed startup, reads, writes, removal, watches, restart
  and shutdown. No fault was injected on the live system.
- Limits: `tests/test_memory_hygiene.c` forces server initialization
  failure. Its allocation wrappers record allocations without forcing
  failure. Do not attribute an allocation-failure result to this file.
  A separate fault-injection run was not verified. The recorded Windows
  job could not start its build VM. No new test run.
- [Issue 11373](https://github.com/QubesOS/qubes-issues/issues/11373)
  concerns concurrent clock RPCs. Cleanup in QubesDB does not limit
  those calls or fix their resource use.

# EXP-U67-01 Benign Verification Evidence

This directory holds non-weaponized benign reachability evidence only (no crash-inducing hypercall payload).
- Benign XTF invariant test source: `../../src/xtf/tests/exp-u67-invariants/main.c`
- Nested Xen `4.19.6-9` release serial log (`GNTTABOP_cache_flush` aligned returns `rc=0` from unprivileged PV64 domU): `../../nested/run-4.19.6-9-release/serial.log`
- Nested Xen `4.19.6-9` debug serial log (`rc=0` from unprivileged PV64 domU): `../../nested/run-4.19.6-9-debug/serial.log`
- Nested Xen `stable-4.22` direct PV64 serial log (`rc=-38` / `-ENOSYS` after `5642a6055c`): `../../nested/run-stable-4.22-release-directpv64/serial.log`
- Nested Xen `staging` direct PV64 serial log (`rc=-38` / `-ENOSYS`): `../../nested/run-staging-release-directpv64/serial.log`

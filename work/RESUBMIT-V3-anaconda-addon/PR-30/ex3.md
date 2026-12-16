For: https://github.com/QubesOS/qubes-issues/issues/1512
For: https://github.com/QubesOS/qubes-issues/issues/10078
Requires: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/77

---

Enabling fails on older ISO because it checks the default-dispvm supported-rpc.qubes.WaitForRunningSystem.

Checklist from installed system and fresh install:

- [x] checkbox marked if there is enough memory to preload, disabled otherwise
- [x] checkbox disabled when when unchecking *Create default system qubes*
- [x] proceeding with the checkbox marked, runs the salt state and sets the feature
- [x] proceeding with the checkbox unchecked, does not set the feature

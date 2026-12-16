Disable preload pillar post installation to avoid enforcing preloading, from the default disposable template, in case the qvm.default-dispvm state is called. In other words, don't override user settings.

Fixes: https://github.com/QubesOS/qubes-issues/issues/11113

---

Requires:

- https://github.com/QubesOS/qubes-mgmt-salt-base-topd/pull/17

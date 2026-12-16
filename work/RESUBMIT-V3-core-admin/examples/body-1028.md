Newer libvirt package contains such constant, but if qubesd starts before libvirt package is upgraded, it will fail with AttributeError.

For: https://github.com/QubesOS/qubes-core-admin/pull/810

---

Untested.

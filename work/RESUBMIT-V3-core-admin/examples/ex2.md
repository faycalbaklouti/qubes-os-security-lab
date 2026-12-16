The storage change was being done on disposable shutdown, but in case of
a disposable template that had a deferred template and shuts down, its
descendants storage were not being updated.

With this change, descendant qube that is halted has its storage updated
when resetting the active_template of the disposable template.

Fixes: https://github.com/QubesOS/qubes-issues/issues/11182
Co-authored-by: bhuvan-somisetty <somisettybhuvan5@gmail.com>

---

```
openQArun TEST=system_tests_basic_vm_qrexec_gui,system_tests_dispvm
```

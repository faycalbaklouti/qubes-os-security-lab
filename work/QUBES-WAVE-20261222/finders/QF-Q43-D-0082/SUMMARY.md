# Audit Summary: Q43-D-0082

- **Chunk**: `Q43-D-0082` (`tree r43`, class `R43D`, `qubes-core-admin/qubes/vm/qubesvm.py:334-1223`, 890 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Counts
- **Total functions**: 15
- **Clean**: 12
- **Lead**: 1
- **Unreachable**: 2 (`QubesVM.attached_volumes`, `QubesVM.conf_file`)
- **Not-built**: 0

## Leads by Confidence
- **High**: 0
- **Medium**: 0
- **Low**: 1
  - `LEAD Q43-D-0082-01` (`qubes-core-admin/qubes/vm/qubesvm.py:1040`, `QubesVM.bootmode_kernelopts`): Untrusted `boot-mode.kernelopts.<mode>` from `qubes.FeaturesRequest` (StandaloneVM/TemplateVM, up to 3,071 bytes) or paranoid backup restore `admin.vm.feature.Set` (unbounded) bypasses `_setter_kernelopts`'s 512-char Xen boot ABI cmdline cap and is appended after dom0-configured `kernelopts` and `apparmor=1`/`selinux=1` flags in `templates/libvirt/xen.xml:65-71`. Same code present in `r44`.

## Non-Security Reliability Notes (Clean for Security)
- `QubesVM.untrusted_qdb` (`qubesvm.py:1088-1096`): In `r43`, does not catch `qubesdb.Error` when `is_running()` is `True` before `start_qubesdb()` creates the socket (fixed in `r44` to return `None`).
- `QubesVM.stubdom_uuid` (`qubesvm.py:996-1005`): Missing `None` check on `xs.read()` causes a TOCTOU `TypeError` in `_vm_uuid_re.match(None)` if the stubdomain exits mid-query, and relies on `assert` (disabled under `-O`). Caught by callers without crashing `qubesd`.
- `QubesVM.default_dispvm` / `QubesVM.management_dispvm` (`qubesvm.py:919-935`): Lack `setter=qubes.vm.setter_disposable_template` in `r43` (added in `r44`), though `DispVM.from_appvm` and `DispVM.__init__` still enforce `template_for_dispvms=True` at spawn time.

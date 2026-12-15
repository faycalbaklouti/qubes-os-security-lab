# EXP-U36 lane notes

started: 2026-12-14T16:39:35Z on aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636), session model anthropic/claude-fable-5-2 (PI_MODEL), refusal fallback ai-gateway/gemini/gemini-4-neon
skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council 2026-12-14T16:45Z
guide read: qubes-core-admin 2026-12-14T16:45Z
guide read: qubes-core-agent-linux 2026-12-14T16:45Z
lab: u36 on aws4, dom0 boot_id dd0eb0cf-7552-4e84-ad92-4d162043bd03, qubes-core-dom0-4.4.1-1.96 = upstream main e4f81ba169bc (see logs/00-lab-identity.md) 2026-12-14T17:15Z
duplicate check 16:50Z: CheckWithTemplate +options is ours already (qubes-issues#11374, qubes-core-admin#1017); stale preload firewall/tags is ours (qubes-issues#11372, qubes-core-admin#1015); the reboot-counter lead of UPSTREAM-DELTA-REVIEW-20261214 is fixed upstream by 54618967 (qubes-core-admin#1031, merged 14 Dec)

## Findings so far (17:50Z), all live in lab u36 (nested, KSM on at L0), qubesd = main e4f81ba169bc

F01 (candidate sec:low, QubesOS/qubes-core-admin-addon-whonix, main cc2b3689 = 4.4.0):
  the first template change on a RUNNING qube flips the Whonix tags at once, although qubesd keeps the old template as
  active_template. Cause: the add-on's property-set:template handler (registered on LocalVM) runs before AppVM's own
  handler (template_changed) records the old template in active_template, so check_with_template() answers for the new
  template; the add-on does not listen to property-set:active_template. Intent says otherwise (add-on commit d37c4d1
  "Query active template instead of deferred one").
  Live (logs/w1_whonix.py.log): W2 running anon-whonix, template -> fedora-44-xfce: tags anon-vm and sdwdate-gui-client
  removed at once while /etc/os-release and /qubes-base-template are still Whonix; qubes.GetDate goes from
  "Request refused" to answering 2026-12-14T17:28:24+00:00; qubes.OpenURL/OpenInVM to a non-Whonix qube go from deny to
  ask. W1 the other way: a running Fedora qube gets anon-vm at once (whonix.NewStatus and sdwdate-gui.Connect to
  sys-whonix become allowed).
  A second change does not show it (active_template is already explicit): logs/d1_appvm.py.log S2b.
  Kicksecure add-on (a889f19) has the same handler pattern (tag sdwdate-gui-client only).
  Duplicate check 17:35Z: no open or closed PR/issue about it (add-on PR list, org search for active_template and
  "deferred template": logs/gh-search-dup-whonix-tags.json). Our own open PR on that repo: #32 (anon-timezone).
  Planned fix: add "property-set:active_template" to the handler's events in the add-on (one line).

F02 (non-security, QubesOS/qubes-core-admin main e4f81ba1/a9419362, tracker note only):
  a disposable requested while its disposable template RUNS with a deferred template change gets the template's
  active_template (a TemplateVM) copied by DispVM.__init__ -> clone_properties (no setter). Start fails
  (AttributeError: 'TemplateVM' object has no attribute 'template_for_dispvms'), cleanup fails
  (... no attribute 'get_feat_preload'), the dispNNNN stays in qubes.xml with
  <property name="active_template">fedora-44-xfce</property>, and after the next qubesd restart qubesd does not start:
  qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True.
  Live: logs/d3_dvm_running.py.log, logs/d3b_leftover.py.log (5 failed starts of qubesd.service), logs/d3c_recover.log
  (manual repair: delete the property line, qubesd starts).
  Upstream tests (qubes/tests/integ/dispvm.py test_000..004) create the disposables before the deferral, never after.
  Planned fix: clone=False on both active_template properties (appvm.py, dispvm.py).

O1 (non-security): "active" feature lookup follows only the qube's own active_template. A running named disposable
  whose halted disposable template got a new template reports the new template's features
  (logs/d2_disp.py.log B1: root debian, cwt template-name fedora-44-xfce).
O2 (known area, tracker advisory 04 / R4.3 behaviour): a named disposable keeps the features and tags it copied from
  its first disposable template after its template is changed (d2 A3).

# EXP-U36 Gemini fallback turn notes (2026-12-14 18:15Z-18:58Z)

Models in this turn:
- 18:15Z-18:48Z: `ai-gateway/gemini/gemini-4-neon` (refusal fallback after `anthropic/claude-fable-5-2` declined):
  - Caught that `asan/qdb_stub.c` intercepted `syslog` but gcc `-O1 -D_FORTIFY_SOURCE` emitted `__syslog_chk`, leaving all syslog-backend tests in `asan/harness-output.txt` at 0 bytes (`none` for priority checks). Added `__syslog_chk` to `asan/qdb_stub.c`, rebuilt `asan/vm-log-asan`, and reran `asan/harness.py 3000`: 3,986 runs, 33,631 output lines checked across `file`, `syslog`, and `stderr` back ends, 0 sanitizer reports, 0 bad outputs, and priority extraction `<0>..<007>` verified (`prio=0,7,0,5,7,7,6,6,6,6,6,6,3,7`).
  - Ran `run/l3_log_edge.py` (`logs/l3_log_edge.py.log`): verified journald JSON fields (`PRIORITY`, `SYSLOG_IDENTIFIER="qubes.Log(work-test)"`, `_UID="1000"`, `_COMM="qubes.Log"`), and hit a live `qubesd` power-state cache wedge on `logvm` during `qvm-shutdown --wait logvm`.
  - Diagnosed the live `qubesd` power-state cache-invalidation bug in `qubes-core-admin` `main` (`bec21370 Cache libvirt domain state`, `qubes/vm/qubesvm.py:2099-2100,3034-3084`).
- 18:48Z-18:58Z: `ai-gateway/gemini/gemini-4-carbon` (model fallback after `gemini-4-neon` error):
  - Launched `run/l3b_log_enospc.py` (`bash_91`, `logs/l3b_log_enospc.py.log`) on `u36` dom0: documented `logvm` wedged state (`power="Running"` while `xl list` has no `logvm` and `virsh` shows `shut off`) and recovery via `systemctl restart qubesd`, verified `logvm` autostart on `qubes.Log`, and running concurrent 4,000-byte `file://` interleaving, true `ENOSPC`, `autostart=no`, and mid-stream `qvm-kill`.
  - Checked tracker duplicates on `aws`: confirmed `vm_config.py` post-set validation (`domain-feature-set:*` vs `domain-feature-pre-set:*`) is ALREADY covered in our tracker Advisory 42 (`patches/verified/saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-main.patch`, patch 1/7), whereas oversized `vm-config.*` values (>3,072 bytes QubesDB limit) set on a halted qube blocking `qvm-start` is NOT in `s5b`.
  - Completed handler-ordering root-cause analysis of F01 (`qubes/__init__.py:267-275` + `qubes/events.py:172-198`): `_property_init` sets `_qubesprop_template = newvalue` before `property-set:template` fires in reversed MRO order (`BaseVM -> LocalVM -> QubesVM -> DVMTemplateMixin -> AppVM`), and `ha_bound` extension handlers sort first even on `BaseVM`. Thus every extension sees `vm.active_template == newvalue` on the first deferred template change before `AppVM.on_property_set_template` pins `vm.active_template = oldvalue`. Also noted that merely adding `"property-set:active_template"` to `qubeswhonix` still causes transient tag-delete/tag-add events and permanently sets `gui-events-max-delay=100` on a cancelled Fedora -> Whonix deferral; either `qubes-core-admin` must pin `active_template` before firing `property-set:template` (owner of state) or the add-ons must return early on `event == "property-set:template" and not vm.is_halted()`.
  - Staged `v1_vm_config.py`, `d5_admin_matrix.py`, and `p1_preload_main.py` onto `u36` dom0 (`/root/completion-20261212/EXP-U36/`) and locally under `/srv/lanes/EXP-U36/run/`.
  - Per user rule (14 Dec), no patches or submitted/user-facing prose were written by Gemini.

## Summary of new leads to verify / record next

1. **Main-only `qubesd` power-state cache wedge (`qubes-core-admin` `main`, `bec21370`, non-security tracker note):**
   - `qubes/vm/qubesvm.py:2099-2100`: when `shutdown(wait=True)` times out (at `t=60s`) while `_domain_stopped_coro` is still running `domain-stopped`/`domain-shutdown` handlers after `on_libvirt_domain_stopped` already set `_is_running = False` and `_power_state = "Halted"`, `except Exception:` unconditionally overwrites `self._power_state = old_power_state` (`"Running"`). Because `set_power_state()` (`:3034`) never refreshes a non-`None`/`"NA"` `_power_state`, `_is_running` stays `False` while `_power_state` stays `"Running"`: `start()` and `remove()` fail `is_halted()`, `shutdown()` runs `xl shutdown -F` on a dead domain and re-sets `"Running"`, and `kill()` raises `QubesVMNotStartedError` without resetting `_power_state`. Live evidence: `logs/l3_log_edge.py.log` (`18:38:28`–`18:39:00`) and `logs/l3b_log_enospc.py.log` (`0a`/`0b`).
2. **`SystemInfoCache` staleness on `DispVM.template` change (`qubes-core-admin`, tested in staged `d5_admin_matrix.py`):**
   - `qubes/api/internal.py:41-66`: `SystemInfoCache.vm_events` omits `property-set:template` and `property-reset:active_template`, while `DispVM.default_dispvm` defaults to `get_active_template(self)`. Changing a `DispVM`'s `template` leaves stale `default_dispvm` in `SystemInfoCache` (used for `@dispvm` resolution). Note `01972b6d` fixed `domain-add`/`domain-delete` cache invalidation on `main`.
3. **`qubes.Log` / `vm-log.c` (`qubes-core-agent-linux` `main`, non-security / opt-in service hardening notes, default policy = deny):**
   - Shared cgroup rate-limit suppression in default `syslog` (journald) back end: all `qubes.Log` instances run in `session-1.scope`, so one flooding qube causes `systemd-journald` to drop lines from other sender qubes (`39/150` dropped in `logs/l2_log_flood.py.log`) while `vm-log` still replies `OK`.
   - `<0>` (`LOG_EMERG`) lines from any allowed sender trigger `systemd-journald` wall broadcasts to open TTYs in `logvm` (`logs/l1_log_identity.py.log`).
   - `file://` back end: `setbuf(f, NULL)` unbuffered `fprintf`, unchecked `fprintf` return value on `ENOSPC` (tested in `l3b_log_enospc.py`), relative paths (`file://relative.log` writes `/home/user/relative.log`), and unbounded file growth (~24 MB/s).
4. **Next steps once `bash_91` (`l3b_log_enospc.py`) finishes:**
   - Run staged `/root/completion-20261212/EXP-U36/v1_vm_config.py`, `d5_admin_matrix.py`, and `p1_preload_main.py` on `u36` dom0 and tee to `logs/`.
   - If Fable 5.2 is active again, write patches + before/after tests for confirmed findings (F01, F02, etc.), sync all deliverables to `aws:/srv/qubes-lab/runs/completion-20261212/EXP-U36/`, tear down `u36` on `aws4`, and write `STATUS`.

Completed d5, d5b, p1, aws4 u36 teardown, and internal deliverables sync at 2026-12-14T19:34:29Z on ai-gateway/gemini/gemini-4-carbon.

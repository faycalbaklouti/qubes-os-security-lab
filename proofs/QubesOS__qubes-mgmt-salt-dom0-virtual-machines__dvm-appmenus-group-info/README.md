# Tracker-Only Proof: `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` `group.info` for `qubes` user in DVM appmenus states

- **Disposition**: Tracker-only (`[bug:low]`, functional non-default multi-user / zero-user Salt state bug found by code analysis with no open user report).
- **Upstream base (`main`)**: `e0836d5424d984fa4e3ba69509889efd44bb7dfe` (`fix.patch` verified clean via `git apply --check`).
- **Evidence tier**: Live R4.3.2 `qubesctl --dom0-only group.info qubes` check (confirmed `members: ['user']` on `boot_id=24496f04-737e-4e14-9bc8-e8e71ace04e5`, nested lab, KSM on at L0) + Jinja2/YAML render tests in Fedora 41 container.

## Summary of Results

| Check (`qvm/default-dispvm.sls` & `qvm/whonix-workstation-dvm.sls`) | Stock (`e0836d54`) | Patched (`fix.patch`) | Raw Log |
|---|---|---|---|
| 2 users in `qubes` group (`["user", "admin2"]`) | `runas: 'user  admin2'` (fails Salt state) | `runas: 'user'` | [before-render.txt](before-render.txt), [after-render-verify.txt](after-render-verify.txt) |
| 0 users in `qubes` group (`[]`) | `runas: None` (runs `qvm-appmenus` as root) | `cmd.run` block omitted (`[]`) | [before-render.txt](before-render.txt), [after-render-verify.txt](after-render-verify.txt) |
| 1 user in `qubes` group (`["user"]`, default) | `runas: 'user'` | `runas: 'user'` | [after-render-verify.txt](after-render-verify.txt) |

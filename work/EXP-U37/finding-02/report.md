# EXP-U37-02: the Journalist Interface client-auth key travels to every management disposable

`securedrop-manage apply` copies the dom0 user config into `/srv/salt/securedrop_salt/config.json`. That file carries `hidserv.hostname` and `hidserv.key`, the Tor v3 client-auth key for the Journalist Interface. For every qube it configures, Qubes' Salt integration (`qubessalt.ManageVM.prepare_salt_config_for_vm()`) copies the whole `/srv` tree, pruning only `pillar_roots`, into a management disposable (`disp-mgmt-<target>`). So each apply hands the key to the management disposable of sys-usb (when sys-usb is not disposable), sd-log, sd-app, the SecureDrop templates and so on. Only sd-proxy needs the key, and it already gets it through vm-config.

Upstream fixed the same exposure for the submission private key in freedomofpress/securedrop-workstation#2026 ("each provisioning run hands an instance-wide secret to a management disposable for every configured qube"), with a follow-up in #2057. The hidserv key was left in config.json. Open issue #1325 discusses the class but not this key.

## Attacker and impact

- Attacker: a compromised Salt target (for example a non-disposable sys-usb, or sd-log) that also compromises its management disposable during the next apply. Qubes treats the management disposable as reachable by its target. This second step was not demonstrated.
- Gained: the onion address and client-auth key, which let the holder reach the Journalist Interface login page from outside the workstation. Login still needs journalist credentials and 2FA.
- Suggested tag `[bug:low]` (hardening).

## Evidence (live, nested lab u37, dom0 function level against the installed code)

`poc/04-salt-config-leak.log`:

```
TARGET=sys-usb staged_config_exists=True has_hidserv_key=True keys=['environment', 'hidserv', 'submission_key_fpr', 'vmsizes']
TARGET=sd-viewer-debian-13 staged_config_exists=True has_hidserv_key=True ...
TARGET=sd-admin-debian-13 staged_config_exists=True has_hidserv_key=True ...
TARGET=untrusted staged_config_exists=True has_hidserv_key=True ...
```

The lab used the throwaway values `aaaa...22.onion` / `AAAA...22`, never a real instance. Which targets an apply really configures comes from `securedrop_manage/main.py` (`configure()` with explicit `--targets`, including `sys-usb` when it is not disposable). The function-level test covers staging only, not a full Salt run against a hostile target.

## Patch (prototype) and verification

`patch/02-no-hidserv-secret-in-salt-tree.patch` stages only `{"environment": ...}` in the Salt tree (as `copy_admin_config` already does) and has the dom0-only states read the full config from the dom0 user config directory. Three arms in `poc/verify-finding-02.log`:

| Arm | staged copy has `hidserv.key` | sd-proxy `SD_PROXY_ORIGIN_KEY` | sd-app `SD_SUBMISSION_KEY_FPR` |
|---|---|---|---|
| before | True | set | set |
| patched (states re-applied) | False | set (len 52) | set |
| reverted | True | set | set |

## Reporting

Hardening, so tracker-only while non-security submissions are stopped. It matches the shape of the public PR #2026, so a small public PR would fit the project's own practice if submissions reopen. The patch was written in this lane by Gemini 4 Neon and Claude Opus 5.5, not by Fable, and needs a Fable rewrite.

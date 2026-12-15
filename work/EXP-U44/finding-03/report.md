# Finding 03: `qubes-desktop-linux-manager` `main` (`a8d226d`) Emits Blanket `ctap.ClientPin *` Allow Rules and `deny_all_policy` Has a `+u2f.Register` Typo

**Severity & classification:** Low (policy hardening / cross-repo interaction with `QubesOS/qubes-issues#11131` and `QubesOS/qubes-app-u2f#44`; non-QSB).
**Upstream / duplicate status:** `tracker-only` (relates to `#11131` / PR `#44`, not yet shipped in 4.3.2 `qubes-desktop-linux-manager-4.3.26-1.fc41`, and non-security submissions are paused 14 Dec).

## Details

1. **Blanket `ctap.ClientPin *` rule added on `main` (`qubes_config/global_config/usb_devices.py:739-755`, commit `a8d226d` merged in PR `#317`):**
   - On shipped Qubes OS 4.3.2 (`qubes-desktop-linux-manager-4.3.26-1.fc41`), verified live on `perf3bm`, `U2FPolicyHandler.save()` does **not** emit `ctap.ClientPin` or `ctap.GetInfo` rules.
   - On `main` (`364dc8a`), `U2FPolicyHandler.save()` now emits `ctap.ClientPin * <vm> <sys-usb> allow` for every qube with U2F/CTAP enabled.
   - Even after `QubesOS/qubes-app-u2f#44` lands (splitting `ctap.ClientPin` by subcommand argument `+set-pin`, `+change-pin`, etc.), this wildcard `*` rule will automatically match `+set-pin` and `+change-pin` unless Global Config prepends explicit deny rules:
     ```
     ctap.ClientPin +set-pin @anyvm @anyvm deny
     ctap.ClientPin +change-pin @anyvm @anyvm deny
     ```
2. **Wrong service argument in `deny_all_policy` (`usb_devices.py:279`):**
   - `self.deny_all_policy` writes `policy.RegisterArgument +u2f.Register @anyvm @anyvm deny`.
   - `qctap-make-credential` registers `+u2f.Authenticate` (not `+u2f.Register`), and the matching disable branch at lines 768-775 already uses `argument=f"+{self.AUTH_POLICY}"`. This has no immediate exploit because qrexec defaults to deny when no allow rule exists, and `u2f.Authenticate * @anyvm @anyvm deny` at priority 50 overrides `60-registered-arguments.policy`, but it leaves a stale/wrong rule in `50-config-u2f.policy`.
3. **Missing services in `ConflictFileHandler` (`usb_devices.py:359-365`):**
   - After `a8d226d` added `GETINFO_POLICY` (`ctap.GetInfo`) and `PIN_POLICY` (`ctap.ClientPin`), `ConflictFileHandler` was not updated to include them in `service_names`, so conflicting lower-numbered policy files overriding `ctap.ClientPin` or `ctap.GetInfo` are not reported in Global Config.

## Verification

Inspected both installed `qubes-desktop-linux-manager-4.3.26-1.fc41` on bare-metal `perf3bm` and `QubesOS/qubes-desktop-linux-manager` `main` at `364dc8a` (`git show a8d226d -- qubes_config/global_config/usb_devices.py`).

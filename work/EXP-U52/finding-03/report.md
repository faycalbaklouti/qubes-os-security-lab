# EXP-U52-03: `deeplow/qubes-terraform-poc` — Broken documented qrexec policies, undocumented dom0-root scope of `qubes_policy`/`qubes_prefs`, unconditional `--nogpgcheck`, and `render_rule` newline injection

- **Target:** `deeplow/qubes-terraform-poc` (pinned commit `5f8494db405619ee27033ce0dfba2eeaa8fd92e5` in `deeplow/qubes-mgmt-tool-parity` `368179f7`, and upstream `master` `20808638111d3c1d216fccf4eb79fbbb28297b28`).
- **Classification:** **Tracker-only (documentation, policy-scope, and hardening bugs; non-security under the 14 Dec submission rule)**.

## Findings verified live on Qubes OS 4.3.2 (`perf3bm` bare metal KSM off + `EXP-U7` policy matrix)

1. **Verbatim minimal policy in `README.md:235-250` fails to parse (`PolicySyntaxError`) and omits required verbs:**
   - Every rule in `README.md:235-240, 248-249` omits the `allow` action keyword (`admin.vm.Create.AppVM * work @adminvm target=dom0`). Confirmed with Qubes' real `qrexec.policy.parser.FilePolicy`:
     `PolicySyntaxError: .../30-qubes-tf.policy:1: invalid action: target=dom0` (`poc/tf-live-bm.log`, `poc/policy-matrix-results.json`).
   - Even after inserting `allow`, live CRUD testing of `QubesVmAdapter` on bare-metal `perf3bm` (`poc/tf-live-bm3.log`) showed `create_or_update` with tags fails without `admin.vm.tag.Get` (`Service call error: Request refused`), and `delete()` fails without `admin.vm.Kill` (because vendored `qubes_helper.py:316` calls `self.destroy()` -> `vm.kill()` before `remove`).
2. **Broader fallback policy in `README.md:260-270` confuses `include/admin-global-rwx` with `include/admin-local-rwx`:**
   - `README.md:267-270` instructs putting `work @tag:created-by-work allow target=@adminvm` in `include/admin-global-rwx`.
   - As verified against shipped `/etc/qubes/policy.d/90-admin-default.policy` and live on `perf3bm` (`poc/tf-live-bm.log`), `include/admin-global-rwx` only governs dom0-global services (which target `@adminvm`, not `@tag:created-by-work`), while per-VM write services (`admin.vm.property.Set`, `admin.vm.Remove`, `admin.vm.tag.Set`, etc.) use `include/admin-local-rwx`. With the README rules, `app.add_new_vm("AppVM", ...)` failed live with `QubesDaemonAccessError: Service call error: Request refused`.
3. **Undocumented dom0-root equivalence of `qubes_policy` and `qubes_prefs`:**
   - `qubes_provider/resources/policy.py` (`qubes_policy`) requires `include/admin-policy-rwx` (`policy.Replace`, `policy.Remove` on `@adminvm` — verified 9 `policy.*` grants in `poc/policy-matrix-results.json`). Any compromised management qube with `policy.Replace` can write a top-priority policy granting itself `qubes.VMRootShell` or full `admin.*` against `dom0`.
   - `qubes_provider/resources/prefs.py` (`qubes_prefs`) requires `admin.property.Set` and `admin.property.Reset` on `@adminvm`, letting the management qube redirect `updatevm`, `management_dispvm`, `default_template`, `default_netvm`, or `default_guivm` system-wide.
   - Neither `README.md` nor the resource docstrings warn that enabling these resources turns the management qube into a dom0-equivalent trust domain.
4. **Unconditional `--nogpgcheck` for `origin = { type = "rpm" }` (`qubes_adapter.py:407`) and direct network template download (`--updatevm ""`, line 409):**
   - `origin = { type = "rpm" }` always passes `["install", "--nogpgcheck", origin["path"]]` to `qvm-template` with no option to require GPG verification on local template RPMs.
   - `origin = { type = "repo" }` passes `--updatevm ""` so the management qube downloads template packages directly over its own network instead of isolating network fetches in the dedicated UpdateVM (`qubes-mgmt-tool-parity` `L1-ISOLATION` risk if the management qube also holds broad Admin API grants).
   - `examples/local-exec/main.tf:33` interpolates `${qubes_vm.exec_demo.name}` into a shell command running `qvm-run --pass-io` directly from the management qube rather than a per-target disposable.
5. **Policy rule newline injection in `qubes_provider/utils/policy.py:46-61`:**
   - `render_rule()` joins fields with `	` without rejecting `
`, ``, or whitespace, and `validate()` parses the combined string with `StringPolicy`.
   - Verified live on `perf3bm` (`poc/tf-live-bm3.log`): passing `action = "allow
qubes.VMShell	*	work	dom0	allow"` produced two valid qrexec rules and passed `tf_policy.validate()`. Rated hardening/low because HCL inputs are normally authored by the administrator; only crosses a boundary if untrusted variable data flows into `qubes_policy.rules`.
6. **Compositional note with stock Qubes OS 4.3.2 (`EXP-U23-04`, do not duplicate):**
   - Verified live on `perf3bm` (`poc/tf-live-bm3.log`): a management qube granted `admin.vm.Create.AppVM` + `admin.vm.tag.Set` on `@tag:created-by-<mgmt>` can tag a created VM with `backup-restore-mgmt` on stock `qubes-core-dom0-4.3.53-1.fc41`, inheriting the stock `qubes-core-admin` tag-protection flaw already reported in `EXP-U23-04`.

## Patch (tracker-only)

- `patch/0001-qubes-terraform-poc-policy-guard-and-readme-fixes.patch` (verified with `python3 -m py_compile` and `git apply --check` against `20808638`).

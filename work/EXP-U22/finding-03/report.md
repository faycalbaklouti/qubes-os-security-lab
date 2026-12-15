# EXP-U22-03: `qubes-guid` `handle_create()` leaks an 88-byte `struct windowdata` on rejected `MSG_CREATE` dimensions

`handle_create()` in `gui-daemon/xside.c` allocates `vm_window = calloc(1, sizeof(struct windowdata))` (`88` bytes) before reading `struct msg_create` and running `VERIFY((int) untrusted_crt.width >= 0 && (int) untrusted_crt.height >= 0)`. Whenever `VERIFY()` rejects negative dimensions and returns early (after an ignored verification dialog in `dom0`), `vm_window` is never freed.

## Scope and Threat-Model Classification

- Component: `QubesOS/qubes-gui-daemon` (`4.3.20-1.fc41` and `main` `4d8c2519ec7037d4cf7199404505418d343e401d`, `gui-daemon/xside.c`)
- Severity: `LOW` (non-security error-path memory leak)
- Upstream disposition: `tracker-only (code analysis, no user report)`
- Boundary and impact: `VERIFY()` calls `ask_whether_verify_failed()` (`xside.c:154-224`), which spawns a synchronous `zenity` or `kdialog` prompt in `dom0` (default button: "Terminate" -> `qvm-kill`). The `88`-byte leak occurs once each time a `dom0` user clicks "Ignore". Across `11,053,858` daemon fuzz executions, this site (`xside.c:3237` on `main`, `xside.c:2983` on `4.3.20`; `evidence/leak-sites.txt`) was the **only** heap leak in `qubes-guid` on normal message completion.
- Duplicate check: Checked all tracker advisories (`01`..`65`), `patches/qubes-gui-daemon.patch`, `EXP-U10`, and `QubesOS/qubes-gui-daemon` PRs `#190`..`#201`. Not previously reported.

## Root Cause

In `gui-daemon/xside.c:3234-3250` (`main`; lines `2980-2995` in `4.3.20`):

```c
vm_window = (struct windowdata *) calloc(1, sizeof(struct windowdata));
...
read_struct(g->vchan, untrusted_crt);
VERIFY((int) untrusted_crt.width >= 0 && (int) untrusted_crt.height >= 0);
```

`VERIFY(x)` expands to `do if (!(x) && ask_whether_verify_failed(g, __STRING(x))) return; while(0)`, returning before `vm_window` is inserted into `g->remote2local` or `g->wid2windowdata`.

## Fix and Verification

`patch/qubes-gui-daemon-f03-main.patch` (and `qubes-gui-daemon-f03-r43.patch` for `4.3.20`) moves `read_struct(g->vchan, untrusted_crt)` and `VERIFY(...)` ahead of `calloc(1, sizeof(struct windowdata))`, matching every other handler in `xside.c`.

Verified in `poc/verify_f03.sh` (`poc/before-after.log`) with Clang `-Wall -Wextra -Werror -fsanitize=address,undefined` and the normal-completion allocation tracker:

| Case (`main` `4d8c251` and `4.3.20`) | Stock | Patched |
|---|---|---|
| 5 rejected `MSG_CREATE` messages + 1 valid window lifecycle | `5` leaked blocks (`5 x 88 B = 440 B`) at `handle_create` | `0` leaked blocks (`0 B`), valid window created & destroyed |
| Protocol seed regression (`23` seeds, leak tracker enabled) | n/a | `23/23` pass, `0` leaked blocks |

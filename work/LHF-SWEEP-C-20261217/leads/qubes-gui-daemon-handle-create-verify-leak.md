# Lead: `qubes-guid` leaks `vm_window` on rejected `MSG_CREATE` when `VERIFY` returns early

Plausible severity: LOW (availability/memory leak in dom0 `qubes-guid`, gated behind user clicking "Ignore" or saved `--dontagain`).

## Code reference

- Repository: `QubesOS/qubes-gui-daemon` (commit `4d8c2519ec70`)
- `gui-daemon/xside.c`: `VERIFY(x)` macro (line 88), `ask_whether_verify_failed()` (lines 154-225), `handle_create()` (lines 3231-3289, specifically allocation at line 3237 and `VERIFY` at lines 3250-3251)

## Data path from the other qube

A compromised qube sends a `MSG_CREATE` packet over the GUI vchan to dom0 (or `sys-gui`) `qubes-guid`. `handle_create()` allocates `vm_window = calloc(1, sizeof(struct windowdata))` at line 3237 before reading `untrusted_crt` (line 3248) and validating `(int)untrusted_crt.width >= 0 && (int)untrusted_crt.height >= 0` with `VERIFY(...)` at lines 3250-3251. Because `VERIFY(x)` expands to `if (!(x) && ask_whether_verify_failed(g, #x)) return;`, whenever the user chooses "Ignore" (or has checked "Do not ask again" under KDE `kdialog --dontagain`), `handle_create()` returns without calling `free(vm_window)`, leaking one `struct windowdata` allocation per crafted `MSG_CREATE` message (flagged by `gcc -fanalyzer` `-Wanalyzer-malloc-leak`).

## Threat-model placement

- Attacker and control: a compromised qube controlling GUI protocol `MSG_CREATE` packets over vchan.
- Boundary crossed: qube -> dom0 (or GuiVM) `qubes-guid`.
- Precondition: requires the user to click "Ignore" on the suspicious-GUI warning dialog (or have `--dontagain` saved in KDE) instead of terminating the qube. Availability/memory-leak only (no memory corruption); rated LOW.

## Minimal reproduction idea

Compile `xside.c` (or run a `handle_create()` unit harness with `ask_whether_verify_failed()` returning `1`) under LeakSanitizer and send a `MSG_CREATE` with `untrusted_crt.width = 0xffffffff` (`(int)-1`). LSan reports `sizeof(struct windowdata)` bytes definitely lost at `handle_create` (`xside.c:3237`). Moving `calloc(1, sizeof(struct windowdata))` after the `VERIFY(...)` check closes the leak.

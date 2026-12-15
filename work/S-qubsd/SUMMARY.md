# Lane S: quBSD PR #14 `.Xresources` race closed

PR `BawdyAnarchist/quBSD#14` now reads the jail's `~/.Xresources` inside the jail, so a jail can no longer swap it for a symlink after the check and get host-root `xrdb` to load a host file into its Xephyr. One signed follow-up commit, pushed with `--force-with-lease` (expected old head `a89d5cc`).

| | |
|---|---|
| Upstream base | `f433e66c89b8` |
| Old PR head | `a89d5cc1a3b4` |
| New PR head | `86d7cc8bd59dddbb33c7958554bbb4e20e4f5ba1` (GPG `C639016166787AC6`, "Good signature") |
| GitHub state | open, `mergeable: true`, `mergeable_state: clean`, 2 commits |
| PR description | edited in place: `.Xresources` bullet + one testing sentence (`pr14-body.md`) |

## Diff (`usr/local/libexec/qubsd/qb-cmd`, +10/-3)

```diff
-    local _fn="compose_xresources_modifications" _xresources _q_xres
+    local _fn="compose_xresources_modifications" _xresources _jxres _q_xres
@@
     if [ -z "$_xresources" ] || [ -L "$_xresources" ] || [ ! -f "$_xresources" ] ; then
         _xresources="$HOME/.Xresources"
+    else
+        _jxres="${_xresources#"$R_MNT"}"
     fi
     [ -f "$_xresources" ] && [ ! -L "$_xresources" ] || unset _xresources
 
     # Xresources and DPI go in only now. Always pass -nocpp so jail .Xresources cannot #include host files
+    # Read the jail's file inside the jail; it can be swapped for a symlink before xrdb runs
     if [ "$_xresources" ] ; then
-        _q_xres=$(_shquote "$_xresources") || return $(THROW 4 _generic "Invalid Xresources path")
-        append _CMDS "quiet env DISPLAY=:$_socket xrdb -nocpp -merge $_q_xres"
+        _q_xres=$(_shquote "${_jxres:-$_xresources}") || return $(THROW 4 _generic "Invalid Xresources path")
+        if [ "$_jxres" ] ; then
+            append _CMDS "jexec -l -U '$_USER' '$CELL' cat $_q_xres 2>/dev/null | quiet env DISPLAY=:$_socket xrdb -nocpp -merge"
+        else
+            append _CMDS "quiet env DISPLAY=:$_socket xrdb -nocpp -merge $_q_xres"
+        fi
     fi
```

`jexec -l -U '$_USER' '$CELL'` matches what `life_await_xephyr_launch` already runs in the same Xephyr path (so `$_USER` exists in the base jail even in compat mode). `$_USER` is validated to `[a-zA-Z0-9_.-]` earlier in the script; the jail-relative path still goes through `_shquote`. The pre-existing symlink checks are kept; they now only decide jail file vs host fallback.

## Static checks

- `sh -n` and `dash -n` on the new `qb-cmd`: pass.
- `shellcheck -s sh`: the file has many pre-existing findings (`local`, `return $(THROW ...)`), so not "clean" as a whole. Finding counts per code are identical before and after (`diff sc-pr14.codes sc-fixed.codes` empty), i.e. the change adds no new finding.

## Harness (tier: harness on Linux, not FreeBSD)

`xres-harness/run.sh <qb-cmd> <case> <display>`: N4's harness extended. It extracts the real `_NL`, `_shquote` and `compose_xresources_modifications` from the given file, runs under dash with Xvfb, and stubs `jexec` as `sudo chroot --userspec=65534:65534 <jailroot> /bin/<cmd>` (static busybox as the jail's `cat`), so the read happens with an unprivileged uid inside the jail root. Host "secret" is a fake `master.passwd` line.

| Case | PR head `a89d5cc` (`qb-cmd` sha256 `205c38ba…`) | New head `86d7cc8` (`b354631d…`) |
|---|---|---|
| race: regular file at compose, swapped to symlink to host file before execute | **leak**: `root:	$6$HOSTHASH_SHOULD_NOT_LEAK:...` read back with `xrdb -query` | **no leak**: nothing loaded (symlink resolves inside the jail, target absent) |
| control: symlink already present at compose | nothing composed, nothing loaded | unchanged: nothing composed, nothing loaded |
| normal: regular jail `.Xresources` | `XTerm*background: black` loaded | `XTerm*background: black` loaded (via jexec/cat pipe) |
| host fallback: no jail file, host `~/.Xresources` | `XTerm*foreground: white` loaded | unchanged |

Logs: `xres-harness/{pr14,fixed}-{race,control,normal,hostfallback}.log`.

Not tested: real FreeBSD `jexec` / Xephyr / bspwm on quBSD.

## Left out of the PR (needs live FreeBSD test)

N4's second lead, `_is_x11_app` running jail binaries as unjailed host root via `chroot "$R_MNT" /bin/sh -s` (and the compat variant) on the live jail root, is source-reading only. It needs a live FreeBSD/quBSD test (e.g. `SCHG=none` jail replacing `/bin/sh`, or `ld-elf.so.hints` under `SCHG=sys`) before it is reported or fixed. Not touched here.

## Files (AWS `/srv/qubes-lab/runs/completion-20261212/S-qubsd/`)

`SUMMARY.md`, `results.json`, `fix.diff`, `0001-qb-cmd-read-jail-xresources-inside-jail.patch`, `pr14-body.md`, `qb-cmd.pr14`, `qb-cmd.fixed`, `sc-*.codes`, `xres-harness/`.
Local scratch: `/tmp/opencode/completion-20261212/S-qubsd/` (small clone `repo/`).
Nothing else posted: no comments, no issues.

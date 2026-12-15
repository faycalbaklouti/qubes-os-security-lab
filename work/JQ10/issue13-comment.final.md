Thanks for the fixes on 12 Dec. I checked each item against `main` at `ff1a077` on FreeBSD 14.5:

| # | Item | Status on `ff1a077` |
|---|---|---|
| 1 | `master.passwd` shell reaches host `eval` | fixed (`assert_shell`, b934f99..ead4e21) |
| 2 | `/compat` names reach host `eval` | names fixed (`ff1a077`); see the question below |
| 3 | `xephyr-xclip` Ctrl/Shift stuck after release | still open, #14 is now just this two-line fix |
| 4 | host `xrdb` reads the jail's `.Xresources` | fixed (`jexec ... cat` + `-nocpp`, 2f23ecd) |
| 5 | `exec.created` writes `resolvconf.conf` from the host | fixed (`jexec`, e1a07c9) |
| 6 | VM zvols mounted without `nosuid,noexec` | unchanged; only hardening, your call |

The host `eval` items that made this `[sec:high]` are fixed. What's left here is low priority.

One question about item 2. `exec.poststart` still runs `chflags -fR schg` on the host through paths inside the jail root. `-R` doesn't follow a symlink at the end of the path, but it does follow one in the middle. If root in a rootjail replaces `/compat` or `/usr/local` with an absolute symlink, appjails cloned from it make the host flag host directories. Here 0base pointed `/compat` and `/usr/local` at `/var/q14host/...`, and then `work` was started:

```text
$ qb cmd -y -r 0base "rm -rf /compat /usr/local; ln -s /var/q14host/compatroot /compat; ln -s /var/q14host/native /usr/local"
$ qb cmd -y -r work "sysctl -n security.jail.jailed"
drwxr-xr-x  2 root wheel schg,uarch 3 Dec 12 16:10 /var/q14host/compatroot/x/bin
drwxr-xr-x  2 root wheel schg,uarch 3 Dec 12 16:10 /var/q14host/native/lib
$ echo change >> /var/q14host/native/lib/hostfile   (as host root)
cannot create /var/q14host/native/lib/hostfile: Operation not permitted
```

The only effect I saw is host files becoming immutable until host root clears the flag. There was no code execution and nothing was read. A check like `[ -L "$R_MNT/compat" ]` would close the `/compat` case. The native paths, and a running jail swapping a symlink between the check and `chflags`, need a different approach. That could mean setting the flags before `/etc/rc` starts the jail's processes, or from inside the jail. Which direction would you prefer? Or is this acceptable for rootjails, since they're trusted templates anyway?

Record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/05c121f10b0fbd61e8dc7a9573707b7250bbc657/proofs/BawdyAnarchist__quBSD__14-rebase-ff1a077/README.md

Written with AI assistance.

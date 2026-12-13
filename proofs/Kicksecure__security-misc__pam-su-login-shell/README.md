# security-misc: `su -l` skips the "members of group sudo only" rule (kept in this tracker, not sent upstream)

security-misc lets only members of group `sudo` use `su`. The rule is applied by a small helper that checks whether
the PAM service is `su`. A login shell (`su -`, `su -l`, `su --login`) authenticates as the PAM service `su-l`, so
the helper says "not su" and the group rule is skipped. With the one-line fix the helper matches both names.

The impact is low. On Whonix 18 ordinary users cannot run `su` at all by default, because permission-hardener sets
`/usr/bin/su` to mode 0744 (seen on the Whonix-Gateway 18 template). The rule only matters on a system where the
administrator has allowed `su` again. Even then the user still needs the target account's password; what is lost is the extra
"group sudo only" barrier. Both accounts are in the same qube. No user has reported this, so it is recorded here
with a patch and was not sent to the maintainers.

## Result

`user` is not in group `sudo` and knows the password of `u15target`. `u15admin` is in group `sudo`.

| Command | security-misc-shared 3:54.2-1 (stable) | 3:54.2-1 + fix |
|---|---|---|
| default system, as `user`: `su u15target`, `su -l u15target` | cannot execute `su` (mode 0744) | not run again |
| `su` allowed again, as `user`: `su u15target -c id` | `su: Permission denied` | `su: Permission denied` |
| as `user`: `su -l u15target -c id` | runs as `u15target` | `su: Permission denied` |
| as `user`: `su - u15target -c id` | runs as `u15target` | `su: Permission denied` |
| as `u15admin`: `su u15target -c id`, `su -l u15target -c id` | both run as `u15target` | both run as `u15target` |

Before (`logs/02-before.log`):

```text
PAM_SERVICE=su -> exit 1
PAM_SERVICE=su-l -> exit 0
--- default state: user cannot run su at all
as user: su u15target -c id -> exit 1: runuser: failed to execute su: Permission denied
as user: su -l u15target -c id -> exit 1: runuser: failed to execute su: Permission denied
--- user (not in group sudo), knows u15target's password
as user: su u15target -c id -> exit 1: su: Permission denied
as user: su -l u15target -c id -> exit 0: Password: uid=1002(u15target) gid=1002(u15target) groups=1002(u15target)
as user: su - u15target -c id -> exit 0: Password: uid=1002(u15target) gid=1002(u15target) groups=1002(u15target)
su[2627]: pam_wheel(su:auth): Access denied to 'user' for 'u15target'
su[3215]: pam_unix(su-l:session): session opened for user u15target(uid=1002) by (uid=1000)
```

After (`logs/02-after-rerun.log`):

```text
PAM_SERVICE=su -> exit 1
PAM_SERVICE=su-l -> exit 1
as user: su u15target -c id -> exit 1 after 8 s: su: Permission denied
as user: su -l u15target -c id -> exit 1 after 7 s: su: Permission denied
as user: su - u15target -c id -> exit 1 after 7 s: su: Permission denied
as u15admin: su u15target -c id -> exit 0 after 10 s: Password: uid=1002(u15target) gid=1002(u15target) groups=1002(u15target)
as u15admin: su -l u15target -c id -> exit 0 after 8 s: Password: uid=1002(u15target) gid=1002(u15target) groups=1002(u15target)
su[15857]: pam_wheel(su-l:auth): Access denied to 'user' for 'u15target'
su[17633]: pam_wheel(su-l:auth): Ignoring access request 'u15admin' for 'u15target'
```

In the helper's exit code, 1 means "this is su, apply pam_wheel" and 0 means "skip pam_wheel"
(`auth [success=1 default=ignore] pam_exec.so ... pam_only_if_su` followed by
`auth requisite pam_wheel.so group=sudo`).

## Environment

Evidence tier: live on a real Whonix 18 qube, with the real `su` (util-linux 2.41.5), the real PAM stack and the
real package before and after.

- Qube: `u15-kick`, a StandaloneVM cloned from the `whonix-gateway-18` template of Qubes OS 4.3.2 after the template
  was updated from the Whonix and Kicksecure stable repositories on 13 Dec 2026 (Debian 13.8,
  `security-misc-shared 3:54.2-1`, `libpam-modules 1.7.0-5`). No netvm. Qube boot_id
  `3c461651-8b51-47b4-989d-a05bde957e6d`.
- Host: a nested Qubes OS 4.3.2 lab under KVM (dom0 boot_id `07079abe-d80c-4fdd-bd81-e60d4dc8d213`,
  `qubes-core-dom0 4.3.53`). KSM is on at the outer host (L0). Nothing here depends on timing or memory accounting.
- Before: the official 3:54.2-1 package. `pam_only_if_su` sha256 `7805e813f212316f...`.
- After: `security-misc-shared_54.2-1+expu15f02_all.deb` (sha256 `0de890871197e716...`), built with
  `dpkg-buildpackage` from tag `54.2-1` plus the patch and installed with `dpkg -i`. It differs from a rebuild of the
  tag only in `pam_only_if_su` and the changelog, and that rebuild has the same files as the official package
  (`package-build/build02.out`). `pam_only_if_su` sha256 `ec771578259641be...`.
- `su` was made executable for other users the documented way: a file in `/etc/permission-hardener.d/` with
  `/usr/bin/su exactwhitelist`, then `permission-hardener enable`. That is an opt-in, not the default.

The first after-run (`logs/02-after.log`) is kept for completeness but proves nothing: each `su` call ran into the
script's 20 s limit, because the PAM helpers of security-misc are slow in this nested lab right after a package
install. The run was repeated with a 300 s limit once the qube was idle; each call then took 7 to 10 s.

The package that ships in the Qubes OS 4.3.2 Whonix templates, 3:53.0-1, has the same helper logic (`su` exits 1,
`su-l` exits 0) and the same default mode 0744 on `/usr/bin/su` (`logs/shipped-template-check.log`). It was not run
through the before/after test.

## Commands

```text
# dom0
qvm-run -p -u root u15-kick 'bash /run/u15/t02.sh'                      # before
qvm-run -p -u root u15-kick 'dpkg -i /root/u15/debs/security-misc-shared_54.2-1+expu15f02_all.deb'
qvm-run -p -u root u15-kick 'T02_LIMIT=300 bash /run/u15/t02.sh'        # after
```

`scripts/t02.sh` creates the two accounts, feeds the password on standard input and runs each `su` with `runuser`.

## Patch

`patch/0001-pam_only_if_su-also-match-the-su-l-PAM-service.patch` (base: Kicksecure/security-misc `3e4f1dae`,
applies to tag `54.2-1`): one changed line.

## Not covered

- A graphical or console login session. The calls were made with `runuser` from a root shell, with the password on
  standard input.
- Kicksecure itself and Whonix-Workstation. The package and the PAM profile are the same there; they were not run.

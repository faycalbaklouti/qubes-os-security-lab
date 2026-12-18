# security-misc: `su -l` skips the "members of group sudo only" rule (kept in this tracker, not sent upstream)

security-misc lets only members of group sudo use su. A small helper applies that rule by checking whether the PAM service is `su`. A login shell (`su -`, `su -l`, `su --login`) authenticates as the PAM service `su-l`, so the helper says "not su" and the group rule is skipped. With the one-line fix the helper matches both names.

The impact is low. On Whonix 18 ordinary users cannot run `su` at all by default, because permission-hardener sets `/usr/bin/su` to mode 0744 (seen on the Whonix-Gateway 18 template). The rule only matters on a system where the administrator has allowed `su` again. Even then the user still needs the password of the target account, and only the extra "group sudo only" barrier is lost. Both accounts are in the same qube. No user has reported this, so it is recorded here with a patch and was not sent to the maintainers.

The test ran live in a Whonix 18 qube on Qubes OS 4.3.2, with the real `su` and PAM stack, before and after the fix. The output is in [`logs/02-before.log`](logs/02-before.log) and [`logs/02-after-rerun.log`](logs/02-after-rerun.log).

## Result

The account `user` is not in group sudo but has the password of `u15target`. `u15admin` is in group `sudo`. Both runs used security-misc-shared 3:54.2-1 (stable), first as shipped and then with the fix:

| Command | 3:54.2-1 | with the fix |
|---|---|---|
| default system, as `user`: `su u15target`, `su -l u15target` | cannot execute `su` (mode 0744) | not run again |
| `su` allowed again, as `user`: `su u15target -c id` | refused | refused |
| as `user`: `su -l u15target -c id` | runs as the target | refused |
| as `user`: `su - u15target -c id` | runs as the target | refused |
| as `u15admin`: `su u15target -c id`, `su -l u15target -c id` | both run as the target | both run as the target |

Refused means `su: Permission denied`, and the target is `u15target`.

Before, from [`logs/02-before.log`](logs/02-before.log):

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

After, from [`logs/02-after-rerun.log`](logs/02-after-rerun.log):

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

In the exit code of the helper, 1 means "this is su, apply pam_wheel" and 0 means "skip pam_wheel". The PAM stack has `auth [success=1 default=ignore] pam_exec.so ... pam_only_if_su` followed by `auth requisite pam_wheel.so group=sudo`.

## Environment

The live Whonix 18 test used `su` (util-linux 2.41.5), PAM and both package builds.

- Qube: a StandaloneVM cloned from the `whonix-gateway-18` template of Qubes OS 4.3.2, after the template was updated from the Whonix and Kicksecure stable repositories on 13 December 2026. It runs Debian 13.8, `security-misc-shared 3:54.2-1` and `libpam-modules 1.7.0-5`, without a netvm. Its boot_id was `3c461651-8b51-47b4-989d-a05bde957e6d`.
- Host: Qubes OS 4.3.2 running nested under KVM, with dom0 boot_id `07079abe-d80c-4fdd-bd81-e60d4dc8d213` and `qubes-core-dom0 4.3.53`. KSM is on at the outer host (L0), and nothing here depends on timing or memory accounting.
- Before: the official 3:54.2-1 package, with `pam_only_if_su` sha256 `7805e813f212316f...`.
- After: `security-misc-shared_54.2-1+expu15f02_all.deb`, sha256 `0de890871197e716...`. It was built with `dpkg-buildpackage` from tag `54.2-1` plus the patch, then installed. It differs from a rebuild of the tag only in `pam_only_if_su` and the changelog, and that rebuild has the same files as the official package ([`package-build/build02.out`](package-build/build02.out)). Its `pam_only_if_su` has sha256 `ec771578259641be...`.
- For the test, `su` was made executable for other users the documented way. A file in `/etc/permission-hardener.d/` holds the line `/usr/bin/su exactwhitelist`. Then `permission-hardener enable` applies it. That is an opt-in, not the default.

The first after-run, [`logs/02-after.log`](logs/02-after.log), is kept for completeness but is inconclusive. Each `su` call there ran into the 20 s limit of the script, probably because the PAM helpers of security-misc were slow right after the package install. The run was repeated with a 300 s limit once the qube was idle, and each call then took 7 to 10 s.

In a qube of the Whonix-Workstation template of Qubes OS 4.3.2, which was not updated, the shipped package 3:53.0-1 has the same helper logic. The helper exits 1 for `PAM_SERVICE=su` and 0 for `PAM_SERVICE=su-l`. `/usr/bin/su` has the same default mode 0744 there ([`logs/shipped-template-check.log`](logs/shipped-template-check.log)). That package was not run through the before/after test.

## Commands

```text
# dom0
qvm-run -p -u root u15-kick 'bash /run/u15/t02.sh'                      # before
qvm-run -p -u root u15-kick 'dpkg -i /root/u15/debs/security-misc-shared_54.2-1+expu15f02_all.deb'
qvm-run -p -u root u15-kick 'T02_LIMIT=300 bash /run/u15/t02.sh'        # after
```

[`scripts/t02.sh`](scripts/t02.sh) creates the two accounts and feeds the password on standard input. It runs each su call with `runuser`.

## Patch

[The patch](patch/0001-pam_only_if_su-also-match-the-su-l-PAM-service.patch) is based on Kicksecure/security-misc `3e4f1dae` and applies to tag `54.2-1`. It changes one line.

## Not covered

- A graphical or console login session. The calls were made with `runuser` from a root shell, with the password on standard input.
- Kicksecure itself. The package and the PAM profile are the same there, but it was not run.
- The before/after test on Whonix-Workstation. There only the shipped package was checked.

## Files

- [`logs/`](logs/): the before run, both after runs, and the check of the shipped package.
- [`scripts/`](scripts/): the test that ran in the qube.
- [`package-build/`](package-build/): the package builds and their checksums.
- [`patch/`](patch/): the patch.

Models used: tests by Claude Fable 5.2, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance.

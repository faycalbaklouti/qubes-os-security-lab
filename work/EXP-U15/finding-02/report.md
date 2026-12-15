# EXP-U15-02: `pam_only_if_su` matches only `PAM_SERVICE=su`, allowing `su -` / `su -l` to bypass `pam_wheel.so group=sudo`

Kicksecure's `wheel-security-misc` PAM profile restricts `su` to members of the `sudo` group by guarding `pam_wheel.so group=sudo` with `pam_only_if_su`. Because `pam_only_if_su` checks only `PAM_SERVICE=su`, invoking `su -` or `su -l` (`PAM_SERVICE=su-l`) makes the helper exit 0 and skips `pam_wheel.so` completely.

## Affected versions and configuration

- Upstream: `Kicksecure/security-misc` `main` at `3e4f1daed7ed948a8f8736bf43e70fae9c16368c` (`usr/libexec/security-misc/pam_only_if_su#security-misc-shared`, line 19; `usr/share/pam-configs/wheel-security-misc#security-misc-shared`).
- Shipped Qubes OS 4.3.2 (`whonix-gateway-18` `sys-whonix`, Debian 13.5, verified read-only in `live-sys-whonix-readonly.txt`): `security-misc-shared 3:53.0-1` ships the same `pam_only_if_su` script, `/etc/pam.d/su-l` (`auth include su`), and `/etc/pam.d/common-auth` lines 18-19 (`pam_only_if_su` + `pam_wheel.so group=sudo debug`).
- Configuration caveat (verified live on `sys-whonix`): On default Whonix 18 and Kicksecure 18, `permission-hardener` independently strips SUID and group/other execute bits from `/usr/bin/su` (`0744 root:root` in `dpkg-statoverride`), which blocks non-root users from executing `/usr/bin/su` at all. This PAM bypass is directly reachable whenever `/usr/bin/su` is executable by non-root users (for example, after `permission-hardener disable /usr/bin/su`, with `permission-hardener` disabled, or on Debian hosts using `security-misc`'s `wheel-security-misc` PAM policy).

## Root cause

In `/etc/pam.d/common-auth` (generated from `usr/share/pam-configs/wheel-security-misc`):

```text
auth [success=1 default=ignore] pam_exec.so seteuid quiet quiet_log /usr/libexec/security-misc/pam_only_if_su
auth requisite pam_wheel.so group=sudo debug
```

Debian's `util-linux` `su` selects PAM service `su-l` whenever `-`, `-l`, or `--login` is passed. `/etc/pam.d/su-l` runs `auth include su`, which includes `common-auth` with `PAM_SERVICE=su-l`. Because `pam_only_if_su` checks only `[ "${PAM_SERVICE:-}" = "su" ]`, it exits `0` for `su-l`, triggering `[success=1]` and jumping right over `pam_wheel.so group=sudo`.

(Note: `usr/libexec/security-misc/pam-info#security-misc-shared` line 284 has the same `PAM_SERVICE = "su"` check for printing the no-asterisk password-feedback note; left out of this 1-line security patch to keep scope minimal.)

## Defensive reproduction and fix verification

Evidence tier: real Linux `libpam.so.0` + `pam_exec.so` + `pam_wheel.so` execution in an isolated mount namespace (`finding-02/poc/repro_pam_su_l.sh`), paired with read-only live Qubes OS 4.3.2 `sys-whonix` inspection (`live-sys-whonix-readonly.txt`).

| Caller | PAM service | Pre-fix (`3e4f1dae`) | Post-fix (`0001-...patch`) |
|---|---|---|---|
| `nobody` (not in `sudo`) | `su` | `rc=6` (`Permission denied`) | `rc=6` (`Permission denied`) |
| `nobody` (not in `sudo`) | `su-l` | `rc=0` (`Success` - **BYPASS**) | `rc=6` (`Permission denied`) |
| `ubuntu` (in `sudo`) | `su` / `su-l` | `rc=0` / `rc=0` | `rc=0` / `rc=0` |
| `nobody` (non-`su` service) | `other-svc` | `rc=0` (`Success`) | `rc=0` (`Success`) |

The 1-line patch (`finding-02/patch/0001-pam_only_if_su-also-match-su-l-service.patch`) matches both `su` and `su-l` (and does not touch `sudo`, `login`, or any other PAM service). `git apply --check`, `bash -n`, and `shellcheck -x` pass cleanly.

### Verbatim pre-fix output (`finding-02/poc/before.txt`)

```text
=== [PRE-FIX] Testing pam_only_if_su: /srv/qubes-lab/runs/completion-20261212/EXP-U15/src/security-misc/usr/libexec/security-misc/pam_only_if_su#security-misc-shared ===
Host /etc/pam.d/su-l:
#%PAM-1.0
auth		include		su
account		include		su
password	include		su
session		optional	pam_keyinit.so force revoke
session		include		su
group sudo members: ['ubuntu'] (nobody in sudo: False, ubuntu in sudo: True)
  caller=nobody(ruid=65534,euid=0) service=su        -> rc=6 (Permission denied)
  caller=nobody(ruid=65534,euid=0) service=su-l      -> rc=0 (Success)
  caller=ubuntu(ruid=1000,euid=0) service=su        -> rc=0 (Success)
  caller=ubuntu(ruid=1000,euid=0) service=su-l      -> rc=0 (Success)
  caller=nobody(ruid=65534,euid=0) service=other-svc -> rc=0 (Success)
RESULT: FAIL - non-sudo user blocked on su, BYPASSED pam_wheel on su-l!
```

### Verbatim post-fix output (`finding-02/poc/after.txt`)

```text
=== [POST-FIX] Testing pam_only_if_su: /srv/qubes-lab/runs/completion-20261212/EXP-U15/work/patched/sm-f02/usr/libexec/security-misc/pam_only_if_su#security-misc-shared ===
Host /etc/pam.d/su-l:
#%PAM-1.0
auth		include		su
account		include		su
password	include		su
session		optional	pam_keyinit.so force revoke
session		include		su
group sudo members: ['ubuntu'] (nobody in sudo: False, ubuntu in sudo: True)
  caller=nobody(ruid=65534,euid=0) service=su        -> rc=6 (Permission denied)
  caller=nobody(ruid=65534,euid=0) service=su-l      -> rc=6 (Permission denied)
  caller=ubuntu(ruid=1000,euid=0) service=su        -> rc=0 (Success)
  caller=ubuntu(ruid=1000,euid=0) service=su-l      -> rc=0 (Success)
  caller=nobody(ruid=65534,euid=0) service=other-svc -> rc=0 (Success)
RESULT: PASS - non-sudo user blocked on BOTH su and su-l; sudo member and non-su services unaffected.
```

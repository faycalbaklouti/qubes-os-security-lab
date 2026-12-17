# Live thread as read from the GitHub snapshot (taken 2026-12-15T13:08Z)

URL: https://github.com/Kicksecure/systemcheck/issues/7
Title: Legacy etc/sudoers.d/systemcheck bypasses privleap log-checker redaction [bug:low]
State: OPEN
Linked items: [{"source":{"url":"https://github.com/Kicksecure/systemcheck/pull/8","state":"OPEN"}}]

## Current body (verbatim)

Four legacy `NOPASSWD` rules remain in `etc/sudoers.d/systemcheck` (`journalctl --boot --no-pager`, `dmesg ""`, `apparmor-info --boot`, and unrestricted `/usr/sbin/anondate`), letting `user` read unredacted kernel logs outside `privleap`'s `log-checker` boundary on systems with `sudo`.

Opening a PR that removes only those four leftover rules while keeping `onion-time-pre-script` and `fuser` (still used by `helper-scripts` when `privleapd` is unreachable), verified with `visudo -c` and `sudo -n -l` in a Debian trixie container.

Full output of the tests mentioned above (verbatim; only lab host names removed):

<details><summary>Before and after</summary>

Only the systemcheck part of this log is about this issue.

```text
==================================================================
REPOSITORY: tor-control-panel (1c65cc0f0bb1eb783bd1fafe2180692eead2b3d8)
==================================================================
--- [1/2] PRE-FIX (expecting FAIL) ---
FAIL [TCP-2a]: tcpl_parse_torrc accepted non-allowlisted ClientTransportPlugin exec target
FAIL [TCP-2b]: tcpl_parse_torrc accepted unrecognized ClientTransportPlugin when UseBridges=0
FAIL [TCP-1a]: tcp-write-torrc exited 0 and wrote dest_conf=True on invalid torrc directive
FAIL [TCP-1d]: tcp-write-torrc accepted suspicious Unicode (rc=0, dest_conf=True)
FAIL [TCP-1c]: unicode-show falsely flagged valid ASCII torrc (due to invalid '--' arg)
PRE-FIX EXIT CODE: 1
--- [2/2] APPLY PATCH (tor-control-panel.diff) & POST-FIX (expecting PASS) ---
PASS: All tor-control-panel security & functional checks passed.
POST-FIX EXIT CODE: 0

==================================================================
REPOSITORY: Whonix-Installer (44fea807192570900bbb8ceccac0596f7cdd807f)
==================================================================
--- [1/2] PRE-FIX (expecting FAIL) ---
Free Pascal Compiler version 3.2.2+dfsg-32 [2024/01/05] for x86_64
Copyright (c) 1993-2021 by Florian Klaempfl and others
FAIL [WI-1a]: EnsureExePath resolved untrusted binary from CWD/PATH: /tmp/tmp.arofBpQyoP/untrusted_path/VBoxManage
FAIL [WI-2]: Subprocess execution with space-containing path failed or hit wrong binary
FAIL [WI-3]: StreamSaveToFile silently swallowed file write failure without raising
PRE-FIX EXIT CODE: 1
--- [2/2] APPLY PATCH (Whonix-Installer.diff) & POST-FIX (expecting PASS) ---
Free Pascal Compiler version 3.2.2+dfsg-32 [2024/01/05] for x86_64
Copyright (c) 1993-2021 by Florian Klaempfl and others
PASS: All Whonix-Installer compiled unit & security checks passed.
POST-FIX EXIT CODE: 0

==================================================================
REPOSITORY: derivative-maker (525d0ddd5f29a0cf953b744975e47790dadcdaeb)
==================================================================
--- [1/2] PRE-FIX (expecting FAIL) ---
FAIL [DM-1a]: derivative-update checked out unverified commit b704325710181dff05d222e424fef967bb3e4226 into working tree before verifying refs/heads/topic!
FAIL [DM-1b]: derivative-update --ref origin/master landed on 229c7996b898008605056d6885c750a85297b0c2 (rc=1) instead of C_V2=a18fda99f17193b33ad690cd7c64ba706d0c1af7 (rolled back by unsigned tag refs/tags/origin/master -> C_V0=229c7996b898008605056d6885c750a85297b0c2)
FAIL [DM-1b-sub]: derivative-update --ref origin/master skipped post-checkout 'git_sanity_test --mode submodules'!
FAIL [DM-1c]: derivative-update --tag latest failed (rc=1, HEAD=611d164ca05973c010d818fb17b17829bdd0cd58); DoSed by unsigned tag <public-ip>-unsigned instead of selecting verified <public-ip> (a18fda99f17193b33ad690cd7c64ba706d0c1af7)
PRE-FIX EXIT CODE: 1
--- [2/2] APPLY PATCH (derivative-maker.diff) & POST-FIX (expecting PASS) ---
PASS: All derivative-maker ref-shadowing, post-checkout submodule/tag verification, and --tag latest checks passed.
POST-FIX EXIT CODE: 0

==================================================================
REPOSITORY: systemcheck (53be64f2657bc055d1c730dafa3f8c9b56f6536e)
==================================================================
--- [1/2] PRE-FIX (expecting FAIL) ---
FAIL [SC-1a]: etc/sudoers.d/systemcheck grants user direct NOPASSWD access to raw kernel/journal logs, bypassing privleap log-checker (security-misc#253)
FAIL [SC-1b]: etc/sudoers.d/systemcheck grants unrestricted-argument NOPASSWD access to /usr/sbin/anondate
PRE-FIX EXIT CODE: 1
--- [2/2] APPLY PATCH (systemcheck.diff) & POST-FIX (expecting PASS) ---
PASS: All systemcheck sudoers / privleap log-isolation boundary checks passed.
POST-FIX EXIT CODE: 0

ALL 4 PRE-FIX FAIL -> POST-FIX PASS REGRESSION SUITES SUCCEEDED.
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/Kicksecure__systemcheck__issue-7/test_results.log

</details>

<details><summary>sudo -n -l with the fix</summary>

```text

===== sudoers: upstream =====
  visudo -c: OK
 privleap restricts these to account 'systemcheck' (should be denied):
  ALLOWED   /usr/bin/journalctl --boot --no-pager
  ALLOWED   /usr/bin/journalctl --boot --no-pager --priority=0..4
  ALLOWED   /usr/bin/dmesg
  ALLOWED   /usr/sbin/apparmor-info --boot
 used by the helper-scripts sudo fallback when privleapd is unreachable (should stay allowed):
  ALLOWED   -u sdwdate /usr/libexec/helper-scripts/onion-time-pre-script
  ALLOWED   /usr/bin/fuser /var/lib/dpkg/lock /var/cache/apt/archives/lock
 check_sudo probe (should stay allowed):
  ALLOWED   /usr/bin/test -x /usr/bin/test
 anondate with arbitrary options (informational, all options are read-only):
  ALLOWED   /usr/sbin/anondate --verbose

===== sudoers: sub-f2 =====
  visudo -c: OK
 privleap restricts these to account 'systemcheck' (should be denied):
  denied    /usr/bin/journalctl --boot --no-pager
  denied    /usr/bin/journalctl --boot --no-pager --priority=0..4
  denied    /usr/bin/dmesg
  denied    /usr/sbin/apparmor-info --boot
 used by the helper-scripts sudo fallback when privleapd is unreachable (should stay allowed):
  denied    -u sdwdate /usr/libexec/helper-scripts/onion-time-pre-script
  denied    /usr/bin/fuser /var/lib/dpkg/lock /var/cache/apt/archives/lock
 check_sudo probe (should stay allowed):
  ALLOWED   /usr/bin/test -x /usr/bin/test
 anondate with arbitrary options (informational, all options are read-only):
  denied    /usr/sbin/anondate --verbose

===== sudoers: v2 =====
  visudo -c: OK
 privleap restricts these to account 'systemcheck' (should be denied):
  denied    /usr/bin/journalctl --boot --no-pager
  denied    /usr/bin/journalctl --boot --no-pager --priority=0..4
  denied    /usr/bin/dmesg
  denied    /usr/sbin/apparmor-info --boot
 used by the helper-scripts sudo fallback when privleapd is unreachable (should stay allowed):
  ALLOWED   -u sdwdate /usr/libexec/helper-scripts/onion-time-pre-script
  ALLOWED   /usr/bin/fuser /var/lib/dpkg/lock /var/cache/apt/archives/lock
 check_sudo probe (should stay allowed):
  ALLOWED   /usr/bin/test -x /usr/bin/test
 anondate with arbitrary options (informational, all options are read-only):
  ALLOWED   /usr/sbin/anondate --verbose
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d99ad3fbd31c8735d513987f80ec8c77890721b6/proofs/Kicksecure__systemcheck__issue-7/systemcheck.log

</details>

Written with AI assistance.


## Comments

(none)

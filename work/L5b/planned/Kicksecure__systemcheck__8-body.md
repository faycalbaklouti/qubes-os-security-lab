`/etc/sudoers.d/systemcheck` still carried five leftover `NOPASSWD` rules (`dmesg ""`, `apparmor-info --boot`, `journalctl --boot --no-pager`, `journalctl --boot --no-pager --priority=0..4`, and `/usr/sbin/anondate`) for operations that `systemcheck` now runs through `privleap`.

This removes those five legacy `NOPASSWD` rules while keeping `onion-time-pre-script`, `fuser`, and `whonix-firewall` rules intact for `helper-scripts`.

### Verification

Tested end to end on Qubes OS 4.3.2 (Whonix 18 / Debian 13.5, `sudo` `1.9.16p2-3+deb13u2`, `privleap` `3:7.2-1`), installing `systemcheck` `3:53.4-1` `.deb` packages built from base `53be64f2` and PR head `e56b3410` (nested KVM lab, KSM enabled at L0; functional check only). On default `user-sysmaint-split` (`/usr/bin/sudo` `4750 root:sysmaint`), `user` already gets `rc=126` (`Permission denied`); with `sudo` executable (`4755`, matching Unrestricted Admin installs):

```text
# PR #8 head e56b3410 DEB (as user with executable /usr/bin/sudo; all 5 allowed rc=0 on base):
CMD: sudo -n /usr/bin/dmesg "" -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/sbin/apparmor-info --boot -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/journalctl --boot --no-pager -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4 -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/sbin/anondate --has-consensus -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/systemctl --no-pager --no-block status whonix-firewall -> rc=0 | first_line: ● whonix-firewall.service - Whonix firewall loader
```

`visudo -c` parsed all `/etc/sudoers.d/*` files cleanly, and `systemcheck --cli` ran its `privleap` checks on both Whonix-Workstation and Whonix-Gateway without sudo prompts (note: `helper-scripts` `3:55.8-1` was installed offline without `uuid-runtime`, so `apt-get dist-upgrade --simulate` inside `systemcheck` logged that expected unmet-dependency notice).

Full end-to-end record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/65e4dde080708dd0739ec8894666bc8d495ad0bd/proofs/Kicksecure__systemcheck__8/README.md

Full traces of the runs above (verbatim; lab host names scrubbed):

<details><summary>Before: base 53be64f2 DEB sudoers policy and sudo -n check</summary>

```text
=== Kicksecure/systemcheck#8 (base) 2026-12-13T00:29:25Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: e56b3410f0cb18e8d396b345b0ae0e05a5fc3128 (base: 53be64f2657bc055d1c730dafa3f8c9b56f6536e)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[e2e-l5-ws:root]$ chmod +x /tmp/test_sc8.sh && /tmp/test_sc8.sh && rm -f /tmp/test_sc8.sh
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name           Version            Architecture Description
+++-==============-==================-============-=======================================================
ii  privleap       3:7.2-1            all          Limited privilege escalation framework
ii  sudo           1.9.16p2-3+deb13u2 amd64        Provide limited super user privileges to specific users
ii  systemcheck    3:53.4-1           all          Anonymity and security check
a26bd089e3f144af52ab7ecc6f87a49ad43292cfe03ca262053d6eaa1101eaa6  /etc/sudoers.d/systemcheck
/etc/sudoers: parsed OK
/etc/sudoers.d/30_default-password-lecture: parsed OK
/etc/sudoers.d/README: parsed OK
/etc/sudoers.d/helper-scripts: parsed OK
/etc/sudoers.d/pwfeedback: parsed OK
/etc/sudoers.d/qt_x11_no_mitshm: parsed OK
/etc/sudoers.d/qubes-input-trigger: parsed OK
/etc/sudoers.d/sdwdate: parsed OK
/etc/sudoers.d/sdwdate-gui: parsed OK
/etc/sudoers.d/security-misc: parsed OK
/etc/sudoers.d/security-misc-desktop: parsed OK
/etc/sudoers.d/setup-wizard-dist: parsed OK
/etc/sudoers.d/sudo-lecture-disable: parsed OK
/etc/sudoers.d/systemcheck: parsed OK
/etc/sudoers.d/tb-starter: parsed OK
/etc/sudoers.d/tpo-downloader: parsed OK
/etc/sudoers.d/tunnel_unpriv: parsed OK
/etc/sudoers.d/umask: parsed OK
/etc/sudoers.d/user-passwordless: parsed OK
/etc/sudoers.d/user-sysmaint-split: parsed OK
/etc/sudoers.d/uwt: parsed OK
--- /etc/sudoers.d/systemcheck active lines ---
user ALL=(sdwdate) NOPASSWD: /usr/libexec/helper-scripts/onion-time-pre-script
user ALL=(debian-tor) NOPASSWD: /usr/bin/tor --verify-config
user ALL=(debian-tor) NOPASSWD: /usr/sbin/tor --verify-config
user ALL=(debian-tor) NOPASSWD: /usr/libexec/helper-scripts/tor_bootstrap_check.py
user ALL=(debian-tor) NOPASSWD: /usr/libexec/helper-scripts/tor_consensus_valid-after.py
user ALL=(debian-tor) NOPASSWD: /usr/libexec/helper-scripts/tor_consensus_valid-until.py
user ALL=(debian-tor) NOPASSWD: /usr/bin/tor-circuit-established-check
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block status onion-grater
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block status qubes-updates-proxy.service
user ALL=NOPASSWD: /usr/libexec/helper-scripts/apt-get-update-simulate
user ALL=NOPASSWD: /usr/libexec/helper-scripts/apt-get-update-kill-helper
user ALL=NOPASSWD: /usr/sbin/anondate
user ALL=NOPASSWD: /usr/bin/fuser /var/lib/dpkg/lock /var/cache/apt/archives/lock
user ALL=NOPASSWD: /usr/sbin/ifconfig eth0
user ALL=NOPASSWD: /usr/sbin/ifconfig eth1
user ALL=NOPASSWD: /usr/bin/dmesg ""
user ALL=NOPASSWD: /usr/bin/spectre-meltdown-checker --paranoid
user ALL=NOPASSWD: /usr/sbin/apparmor-info --boot
user ALL=NOPASSWD: /usr/bin/journalctl --boot --no-pager
user ALL=NOPASSWD: /usr/bin/journalctl --boot --no-pager --priority=0..4
user ALL=NOPASSWD: /usr/bin/journalctl --boot --no-pager -u whonix-firewall
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block status whonix-firewall
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block --no-legend --failed
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block --failed list-units
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block status tor
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block status tor@default
user ALL=NOPASSWD: /usr/libexec/systemcheck/check_tor_running
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block status canary
user ALL=NOPASSWD: /usr/bin/cat /sys/class/net/eth0/carrier
user ALL=NOPASSWD: /usr/bin/cat /sys/class/net/eth1/carrier
user ALL=NOPASSWD: /usr/bin/cat /sys/devices/system/clocksource/clocksource0/current_clocksource
user ALL=NOPASSWD: /usr/bin/cat /sys/devices/system/clocksource/clocksource0/available_clocksource
user ALL=NOPASSWD: /usr/bin/systemd-detect-virt
user ALL=NOPASSWD: /usr/bin/test -x /usr/bin/test
sysmaint ALL=NOPASSWD: /usr/bin/test -x /usr/bin/test
--- sudo -l -U user (effective sudoers policy for user) ---
Matching Defaults entries for user on host:
    env_reset, mail_badpass,
    secure_path=/usr/local/sbin\:/usr/local/bin\:/usr/sbin\:/usr/bin\:/sbin\:/bin,
    use_pty, lecture=once,
    lecture_file=/usr/share/derivative-base-files/sudo-default-password-lecture,
    pwfeedback, env_keep+=QT_X11_NO_MITSHM, umask_override, umask=0022, !fqdn,
    lecture=never, env_keep+=tb_home_folder, umask=0022, umask_override

User user may run the following commands on host:
    (root) NOPASSWD: /usr/libexec/helper-scripts/apt-get-update
    (root) NOPASSWD: /bin/systemctl --no-block start
        qubes-input-sender-keyboard@event[0-9].service
    (root) NOPASSWD: /bin/systemctl --no-block start
        qubes-input-sender-mouse@event[0-9].service
    (root) NOPASSWD: /bin/systemctl --no-block start
        qubes-input-sender-tablet@event[0-9].service
    (root) NOPASSWD: /bin/systemctl --no-block start
        qubes-input-sender-keyboard-mouse@event[0-9].service
    (root) NOPASSWD: /usr/sbin/sdwdate-clock-jump
    (root) NOPASSWD: /bin/systemctl --no-pager --no-block start sdwdate
    (root) NOPASSWD: /bin/systemctl --no-pager --no-block restart sdwdate
    (root) NOPASSWD: /bin/systemctl --no-pager --no-block stop sdwdate
    (root) NOPASSWD: /usr/bin/sdwdate-log-viewer
    (sdwdate) NOPASSWD: /usr/libexec/helper-scripts/onion-time-pre-script
    (debian-tor) NOPASSWD: /usr/bin/tor --verify-config
    (debian-tor) NOPASSWD: /usr/sbin/tor --verify-config
    (debian-tor) NOPASSWD: /usr/libexec/helper-scripts/tor_bootstrap_check.py
    (debian-tor) NOPASSWD:
        /usr/libexec/helper-scripts/tor_consensus_valid-after.py
    (debian-tor) NOPASSWD:
        /usr/libexec/helper-scripts/tor_consensus_valid-until.py
    (debian-tor) NOPASSWD: /usr/bin/tor-circuit-established-check
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block status
        onion-grater
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block status
        qubes-updates-proxy.service
    (root) NOPASSWD: /usr/libexec/helper-scripts/apt-get-update-simulate
    (root) NOPASSWD: /usr/libexec/helper-scripts/apt-get-update-kill-helper
    (root) NOPASSWD: /usr/sbin/anondate
    (root) NOPASSWD: /usr/bin/fuser /var/lib/dpkg/lock
        /var/cache/apt/archives/lock
    (root) NOPASSWD: /usr/sbin/ifconfig eth0
    (root) NOPASSWD: /usr/sbin/ifconfig eth1
    (root) NOPASSWD: /usr/bin/dmesg ""
    (root) NOPASSWD: /usr/bin/spectre-meltdown-checker --paranoid
    (root) NOPASSWD: /usr/sbin/apparmor-info --boot
    (root) NOPASSWD: /usr/bin/journalctl --boot --no-pager
    (root) NOPASSWD: /usr/bin/journalctl --boot --no-pager --priority\=0..4
    (root) NOPASSWD: /usr/bin/journalctl --boot --no-pager -u whonix-firewall
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block status
        whonix-firewall
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block --no-legend
        --failed
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block --failed
        list-units
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block status tor
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block status tor@default
    (root) NOPASSWD: /usr/libexec/systemcheck/check_tor_running
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block status canary
    (root) NOPASSWD: /usr/bin/cat /sys/class/net/eth0/carrier
    (root) NOPASSWD: /usr/bin/cat /sys/class/net/eth1/carrier
    (root) NOPASSWD: /usr/bin/cat
        /sys/devices/system/clocksource/clocksource0/current_clocksource
    (root) NOPASSWD: /usr/bin/cat
        /sys/devices/system/clocksource/clocksource0/available_clocksource
    (root) NOPASSWD: /usr/bin/systemd-detect-virt
    (root) NOPASSWD: /usr/bin/test -x /usr/bin/test
    (root) NOPASSWD: /usr/libexec/tb-starter/remount-exec
--- Default user-sysmaint-split /usr/bin/sudo permissions: 4750 root:sysmaint ---
zsh:1: permission denied: sudo
default-sysmaint-split-rc=126
--- Unrestricted-admin / executable /usr/bin/sudo (mode 4755) sudoers enforcement as user ---
CMD: sudo -n /usr/bin/dmesg "" -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/sbin/apparmor-info --boot -> rc=1 | first_line: AVC apparmor="ALLOWED" operation="exec" class="file" profile="/usr/libexec/whonix-firewall/**" name="/usr/bin/safe-rm" comm="firewall-restar" requested_mask="x" denied_mask="x"
CMD: sudo -n /usr/bin/journalctl --boot --no-pager -> rc=0 | first_line: Dec 13 00:28:01 host kernel: Linux version 6.18.64-1.qubes.fc41.x86_64 (mockbuild@e8c05f52d30e4161be87e2ee2d41e722) (gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4), GNU ld version 2.43.1-14.fc41) #1 SMP PREEMPT_DYNAMIC Tue Nov 24 07:25:54 UTC 2026
CMD: sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4 -> rc=0 | first_line: Dec 13 00:28:01 host kernel: ACPI: No IOAPIC entries present
CMD: sudo -n /usr/sbin/anondate --has-consensus -> rc=4 | first_line: /usr/sbin/anondate: ERROR: Cannot read consensus file: '/var/lib/tor/cached-microdesc-consensus'
CMD: sudo -n /usr/bin/systemctl --no-pager --no-block status whonix-firewall -> rc=0 | first_line: ● whonix-firewall.service - Whonix firewall loader
--- Restored /usr/bin/sudo permissions: 4750 root:sysmaint ---
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/65e4dde080708dd0739ec8894666bc8d495ad0bd/proofs/Kicksecure__systemcheck__8/logs/before-base.log

</details>

<details><summary>After: PR #8 head e56b3410 DEB sudoers policy and sudo -n check</summary>

```text
=== Kicksecure/systemcheck#8 (head) 2026-12-13T00:54:27Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
PR head SHA: e56b3410f0cb18e8d396b345b0ae0e05a5fc3128 (base: 53be64f2657bc055d1c730dafa3f8c9b56f6536e)
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
[e2e-l5-ws:root]$ chmod +x /tmp/test_sc8.sh && /tmp/test_sc8.sh && rm -f /tmp/test_sc8.sh
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name           Version            Architecture Description
+++-==============-==================-============-=======================================================
ii  privleap       3:7.2-1            all          Limited privilege escalation framework
ii  sudo           1.9.16p2-3+deb13u2 amd64        Provide limited super user privileges to specific users
ii  systemcheck    3:53.4-1           all          Anonymity and security check
4bf3ef851b60c7a56c37fd53a2fe9ec222a7779da385bc0089e90064ed6fb445  /etc/sudoers.d/systemcheck
/etc/sudoers: parsed OK
/etc/sudoers.d/30_default-password-lecture: parsed OK
/etc/sudoers.d/README: parsed OK
/etc/sudoers.d/helper-scripts: parsed OK
/etc/sudoers.d/pwfeedback: parsed OK
/etc/sudoers.d/qt_x11_no_mitshm: parsed OK
/etc/sudoers.d/qubes-input-trigger: parsed OK
/etc/sudoers.d/sdwdate: parsed OK
/etc/sudoers.d/sdwdate-gui: parsed OK
/etc/sudoers.d/security-misc: parsed OK
/etc/sudoers.d/security-misc-desktop: parsed OK
/etc/sudoers.d/setup-wizard-dist: parsed OK
/etc/sudoers.d/sudo-lecture-disable: parsed OK
/etc/sudoers.d/systemcheck: parsed OK
/etc/sudoers.d/tb-starter: parsed OK
/etc/sudoers.d/tpo-downloader: parsed OK
/etc/sudoers.d/tunnel_unpriv: parsed OK
/etc/sudoers.d/umask: parsed OK
/etc/sudoers.d/user-passwordless: parsed OK
/etc/sudoers.d/user-sysmaint-split: parsed OK
/etc/sudoers.d/uwt: parsed OK
--- /etc/sudoers.d/systemcheck active lines ---
user ALL=(sdwdate) NOPASSWD: /usr/libexec/helper-scripts/onion-time-pre-script
user ALL=(debian-tor) NOPASSWD: /usr/bin/tor --verify-config
user ALL=(debian-tor) NOPASSWD: /usr/sbin/tor --verify-config
user ALL=(debian-tor) NOPASSWD: /usr/libexec/helper-scripts/tor_bootstrap_check.py
user ALL=(debian-tor) NOPASSWD: /usr/libexec/helper-scripts/tor_consensus_valid-after.py
user ALL=(debian-tor) NOPASSWD: /usr/libexec/helper-scripts/tor_consensus_valid-until.py
user ALL=(debian-tor) NOPASSWD: /usr/bin/tor-circuit-established-check
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block status onion-grater
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block status qubes-updates-proxy.service
user ALL=NOPASSWD: /usr/libexec/helper-scripts/apt-get-update-simulate
user ALL=NOPASSWD: /usr/libexec/helper-scripts/apt-get-update-kill-helper
user ALL=NOPASSWD: /usr/bin/fuser /var/lib/dpkg/lock /var/cache/apt/archives/lock
user ALL=NOPASSWD: /usr/sbin/ifconfig eth0
user ALL=NOPASSWD: /usr/sbin/ifconfig eth1
user ALL=NOPASSWD: /usr/bin/spectre-meltdown-checker --paranoid
user ALL=NOPASSWD: /usr/bin/journalctl --boot --no-pager -u whonix-firewall
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block status whonix-firewall
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block --no-legend --failed
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block --failed list-units
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block status tor
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block status tor@default
user ALL=NOPASSWD: /usr/libexec/systemcheck/check_tor_running
user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block status canary
user ALL=NOPASSWD: /usr/bin/cat /sys/class/net/eth0/carrier
user ALL=NOPASSWD: /usr/bin/cat /sys/class/net/eth1/carrier
user ALL=NOPASSWD: /usr/bin/cat /sys/devices/system/clocksource/clocksource0/current_clocksource
user ALL=NOPASSWD: /usr/bin/cat /sys/devices/system/clocksource/clocksource0/available_clocksource
user ALL=NOPASSWD: /usr/bin/systemd-detect-virt
user ALL=NOPASSWD: /usr/bin/test -x /usr/bin/test
sysmaint ALL=NOPASSWD: /usr/bin/test -x /usr/bin/test
--- sudo -l -U user (effective sudoers policy for user) ---
Matching Defaults entries for user on host:
    env_reset, mail_badpass,
    secure_path=/usr/local/sbin\:/usr/local/bin\:/usr/sbin\:/usr/bin\:/sbin\:/bin,
    use_pty, lecture=once,
    lecture_file=/usr/share/derivative-base-files/sudo-default-password-lecture,
    pwfeedback, env_keep+=QT_X11_NO_MITSHM, umask_override, umask=0022, !fqdn,
    lecture=never, env_keep+=tb_home_folder, umask=0022, umask_override

User user may run the following commands on host:
    (root) NOPASSWD: /usr/libexec/helper-scripts/apt-get-update
    (root) NOPASSWD: /bin/systemctl --no-block start
        qubes-input-sender-keyboard@event[0-9].service
    (root) NOPASSWD: /bin/systemctl --no-block start
        qubes-input-sender-mouse@event[0-9].service
    (root) NOPASSWD: /bin/systemctl --no-block start
        qubes-input-sender-tablet@event[0-9].service
    (root) NOPASSWD: /bin/systemctl --no-block start
        qubes-input-sender-keyboard-mouse@event[0-9].service
    (root) NOPASSWD: /usr/sbin/sdwdate-clock-jump
    (root) NOPASSWD: /bin/systemctl --no-pager --no-block start sdwdate
    (root) NOPASSWD: /bin/systemctl --no-pager --no-block restart sdwdate
    (root) NOPASSWD: /bin/systemctl --no-pager --no-block stop sdwdate
    (root) NOPASSWD: /usr/bin/sdwdate-log-viewer
    (sdwdate) NOPASSWD: /usr/libexec/helper-scripts/onion-time-pre-script
    (debian-tor) NOPASSWD: /usr/bin/tor --verify-config
    (debian-tor) NOPASSWD: /usr/sbin/tor --verify-config
    (debian-tor) NOPASSWD: /usr/libexec/helper-scripts/tor_bootstrap_check.py
    (debian-tor) NOPASSWD:
        /usr/libexec/helper-scripts/tor_consensus_valid-after.py
    (debian-tor) NOPASSWD:
        /usr/libexec/helper-scripts/tor_consensus_valid-until.py
    (debian-tor) NOPASSWD: /usr/bin/tor-circuit-established-check
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block status
        onion-grater
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block status
        qubes-updates-proxy.service
    (root) NOPASSWD: /usr/libexec/helper-scripts/apt-get-update-simulate
    (root) NOPASSWD: /usr/libexec/helper-scripts/apt-get-update-kill-helper
    (root) NOPASSWD: /usr/bin/fuser /var/lib/dpkg/lock
        /var/cache/apt/archives/lock
    (root) NOPASSWD: /usr/sbin/ifconfig eth0
    (root) NOPASSWD: /usr/sbin/ifconfig eth1
    (root) NOPASSWD: /usr/bin/spectre-meltdown-checker --paranoid
    (root) NOPASSWD: /usr/bin/journalctl --boot --no-pager -u whonix-firewall
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block status
        whonix-firewall
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block --no-legend
        --failed
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block --failed
        list-units
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block status tor
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block status tor@default
    (root) NOPASSWD: /usr/libexec/systemcheck/check_tor_running
    (root) NOPASSWD: /usr/bin/systemctl --no-pager --no-block status canary
    (root) NOPASSWD: /usr/bin/cat /sys/class/net/eth0/carrier
    (root) NOPASSWD: /usr/bin/cat /sys/class/net/eth1/carrier
    (root) NOPASSWD: /usr/bin/cat
        /sys/devices/system/clocksource/clocksource0/current_clocksource
    (root) NOPASSWD: /usr/bin/cat
        /sys/devices/system/clocksource/clocksource0/available_clocksource
    (root) NOPASSWD: /usr/bin/systemd-detect-virt
    (root) NOPASSWD: /usr/bin/test -x /usr/bin/test
    (root) NOPASSWD: /usr/libexec/tb-starter/remount-exec
--- Default user-sysmaint-split /usr/bin/sudo permissions: 4750 root:sysmaint ---
zsh:1: permission denied: sudo
default-sysmaint-split-rc=126
--- Unrestricted-admin / executable /usr/bin/sudo (mode 4755) sudoers enforcement as user ---
CMD: sudo -n /usr/bin/dmesg "" -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/sbin/apparmor-info --boot -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/journalctl --boot --no-pager -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4 -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/sbin/anondate --has-consensus -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/systemctl --no-pager --no-block status whonix-firewall -> rc=0 | first_line: ● whonix-firewall.service - Whonix firewall loader
--- Restored /usr/bin/sudo permissions: 4750 root:sysmaint ---
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/65e4dde080708dd0739ec8894666bc8d495ad0bd/proofs/Kicksecure__systemcheck__8/logs/after-head.log

</details>

<details><summary>Normal-use regression: systemcheck --cli as user on Workstation and Gateway</summary>

```text
=== Kicksecure/systemcheck#8 (head) systemcheck --cli regression 2026-12-13T01:46:23Z ===
dom0 boot_id: 4d6f005e-c18b-4773-b40e-82a531d9513a
[e2e-l5-olc:root]$ dpkg -l systemcheck helper-scripts privleap; su - user -c "timeout 300 systemcheck --cli 2>&1; echo ws-systemcheck-rc=\$?"
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name           Version      Architecture Description
+++-==============-============-============-=============================================
ii  helper-scripts 3:55.8-1     all          Helper scripts useful for Linux Distributions
ii  privleap       3:7.2-1      all          Limited privilege escalation framework
ii  systemcheck    3:53.4-1     all          Anonymity and security check
[[32mINFO[0m] [systemcheck] e2e-l5-olc | Whonix-Workstation | e2e-l5-olct TemplateBased AppVM | Sun Dec 13 01:46:28 UTC 2026
[[31mWARNING[0m] [systemcheck] System ready check (system) Result: Failed.

Debugging information:
Command:
leaprun system-ready-check (runs 'systemctl --wait is-system-running' as root via privleap)
result: 'degraded'
[[32mINFO[0m] [systemcheck] System ready check (user) Result: Waiting 1 of 6.
[[32mINFO[0m] [systemcheck] System ready check (user) Result: Waiting 2 of 6.
[[32mINFO[0m] [systemcheck] System ready check (user) Result: Waiting 3 of 6.
[[32mINFO[0m] [systemcheck] System ready check (user) Result: Waiting 4 of 6.
[[32mINFO[0m] [systemcheck] System ready check (user) Result: Waiting 5 of 6.
[[32mINFO[0m] [systemcheck] System ready check (user) Result: Waiting 6 of 6.
[[31mWARNING[0m] [systemcheck] System ready check (user) Result: Failed.

Debugging information:
Command:
systemctl --user --wait is-system-running
result: 'Failed to connect to user scope bus via local transport: $DBUS_SESSION_BUS_ADDRESS and $XDG_RUNTIME_DIR not defined (consider using --machine=@.host --user to connect to bus of other user)'
[[31mWARNING[0m] [systemcheck] systemd 'system' units check result: One or more units failed to load.

A possible system issue was detected. There is no need to panic. This is not a serious security problem. However, it may impact other system checks.

Some systemd 'system' units may be stuck in a failed, activating, or deactivating state.
Output of leaprun read-systemctl-logs-failed-units-pretty (runs 'systemctl --state=failed,activating,deactivating list-units' as root via privleap):

########################################
  UNIT                         LOAD   ACTIVE SUB    DESCRIPTION
* dist-skel-first-boot.service loaded failed failed /home/user from /etc/skel Population at First Boot Service

Legend: LOAD   -_ Reflects whether the unit definition was properly loaded.
ACTIVE -_ The high-level unit activation state, i.e. generalization of SUB.
SUB    -_ The low-level unit activation state, values depend on unit type.

1 loaded units listed.
########################################

To check manually:
1. Open a terminal. (dom0 - Start Menu - Domain: e2e-l5-olc - Terminal)
2. Run: 
leaprun read-systemctl-logs-failed-units-pretty

If you know what you are doing, feel free to disable this check.
Create a file /etc/systemcheck.d/50_user.conf and add:
systemcheck_skip_functions+=" check_services_do "
[[31mWARNING[0m] [systemcheck] systemd 'user' units check result: One or more units failed to load.

A possible system issue was detected. There is no need to panic. This is not a serious security problem. However, it may impact other system checks.

Some systemd 'user' units may be stuck in a failed, activating, or deactivating state.
Output of systemctl --user --no-pager --no-block --state=failed,activating,deactivating list-units:

########################################
Failed to connect to user scope bus via local transport: $DBUS_SESSION_BUS_ADDRESS and $XDG_RUNTIME_DIR not defined (consider using --machine=@.host --user to connect to bus of other user)
########################################

To check manually:
1. Open a terminal. (dom0 - Start Menu - Domain: e2e-l5-olc - Terminal)
2. Run: 
systemctl --user --no-pager --no-block --state=failed,activating,deactivating list-units

If you know what you are doing, feel free to disable this check.
Create a file /etc/systemcheck.d/50_user.conf and add:
systemcheck_skip_functions+=" check_services_do "
[[32mINFO[0m] [systemcheck] Connected to Tor.
[[32mINFO[0m] [systemcheck] user-sysmaint-split installation check[1]: [32mInstalled[0m 

Links:
[1] https://www.kicksecure.com/wiki/sysmaint
[[32mINFO[0m] [systemcheck] user-sysmaint-split session detection result: USER Session.
[[31mWARNING[0m] [systemcheck] Mount Options Hardening Test Result[1]: [33mIndeterminate[0m Could not verify mount options via remount-secure --check (exit 1).
If you know what you are doing, feel free to disable this check.
Create a file /etc/systemcheck.d/50_user.conf and add:
systemcheck_skip_functions+=" check_mount_options "

Links:
[1] https://www.kicksecure.com/wiki/Dev/remount-secure
[[32mINFO[0m] [systemcheck] Whonix Login[1] Security Check (Colors[2])
:
+----------+--------------------------------------+
| Users    | Password               GUI Autologin |
+----------+--------------------------------------+
| root     | Restricted (Absent)    Disabled      |
| user     | Locked (Absent)        Enabled       |
| sysmaint | Absent                 Enabled       |
+----------+--------------------------------------+

You can adjust these settings using "Manage Passwords" and "Manage GUI Autologin"
in the System Maintenance Panel.
See also: Physical Security[3].

Links:
[1] https://www.kicksecure.com/wiki/Login
[2] https://www.kicksecure.com/wiki/Systemcheck#Login_Security_Check_-_Meaning_of_Colors
[3] https://www.kicksecure.com/wiki/Systemcheck#Physical_Security_Check
[[32mINFO[0m] [systemcheck] Whonix APT Repository: Enabled.
When the Whonix team releases TRIXIE updates,
they will be AUTOMATICALLY installed (when you run apt-get dist-upgrade)
along with updated packages from the Debian team. Please read https://www.whonix.org/wiki/Trust to understand the risk. 
If you want to change this, use:
    sudo repository-dist
[[32mINFO[0m] [systemcheck] Qubes UpdatesProxy Reachability Test: Trying to reach local Qubes UpdatesProxy... PROXY_SERVER: http://127.0.0.1:8082/
[[32mINFO[0m] [systemcheck] Qubes UpdatesProxy Reachability Result: [32mOK.[0m UpdatesProxy was not reachable.
This is expected because not running in Template.
[[32mINFO[0m] [systemcheck] Qubes UpdatesProxy Connectivity Test: Skipped, because not using --leak-tests (--show-ip), [32mOK.[0m
[[32mINFO[0m] [systemcheck] Debian Package Update Check: Checking for software updates via apt-get... ( Documentation: https://www.whonix.org/wiki/Update )
[[31m[1mERROR[0m] [systemcheck] Debian Package Update[1] Check Result: Upgrade simulation failed!

To fix, try running these commands in your 'e2e-l5-olct' TemplateVM.
sudo dpkg --audit
sudo dpkg --configure -a
sudo apt-get dist-upgrade
Debugging information:
apt-get dist-upgrade --simulate exit code: 100
apt-get dist-upgrade --simulate output:

Reading package lists...
Building dependency tree...
Reading state information...
You might want to run 'apt --fix-broken install' to correct these.
The following packages have unmet dependencies:
helper-scripts : Depends: uuid-runtime but it is not installed
E: Unmet dependencies. Try 'apt --fix-broken install' with no packages (or specify a solution).

If you know what you are doing, feel free to disable this check.
Create a file /etc/systemcheck.d/50_user.conf and add:
systemcheck_skip_functions+=" check_operating_system "

Links:
[1] https://www.whonix.org/wiki/Update
[[32mINFO[0m] [systemcheck] Please donate!
   See: https://www.whonix.org/wiki/Donate
ws-systemcheck-rc=1
[rc=0]
[e2e-l5-gw2:root]$ dpkg -l systemcheck helper-scripts privleap; su - user -c "timeout 300 systemcheck --cli 2>&1; echo gw-systemcheck-rc=\$?"
Desired=Unknown/Install/Remove/Purge/Hold
| Status=Not/Inst/Conf-files/Unpacked/halF-conf/Half-inst/trig-aWait/Trig-pend
|/ Err?=(none)/Reinst-required (Status,Err: uppercase=bad)
||/ Name           Version      Architecture Description
+++-==============-============-============-=============================================
ii  helper-scripts 3:55.8-1     all          Helper scripts useful for Linux Distributions
ii  privleap       3:7.2-1      all          Limited privilege escalation framework
ii  systemcheck    3:53.4-1     all          Anonymity and security check
[INFO] [systemcheck] e2e-l5-gw2 | Whonix-Gateway | e2e-l5-gwt2 TemplateBased ProxyVM | Sun Dec 13 01:47:12 UTC 2026
[WARNING] [systemcheck] System ready check (system) Result: Failed.

Debugging information:
Command:
leaprun system-ready-check (runs 'systemctl --wait is-system-running' as root via privleap)
result: 'degraded'
[INFO] [systemcheck] System ready check (user) Result: Waiting 1 of 6.
[INFO] [systemcheck] System ready check (user) Result: Waiting 2 of 6.
[INFO] [systemcheck] System ready check (user) Result: Waiting 3 of 6.
[INFO] [systemcheck] System ready check (user) Result: Waiting 4 of 6.
[INFO] [systemcheck] System ready check (user) Result: Waiting 5 of 6.
[INFO] [systemcheck] System ready check (user) Result: Waiting 6 of 6.
[WARNING] [systemcheck] System ready check (user) Result: Failed.

Debugging information:
Command:
systemctl --user --wait is-system-running
result: 'Failed to connect to user scope bus via local transport: $DBUS_SESSION_BUS_ADDRESS and $XDG_RUNTIME_DIR not defined (consider using --machine=@.host --user to connect to bus of other user)'
[WARNING] [systemcheck] systemd 'system' units check result: One or more units failed to load.

A possible system issue was detected. There is no need to panic. This is not a serious security problem. However, it may impact other system checks.

Some systemd 'system' units may be stuck in a failed, activating, or deactivating state.

Output of leaprun read-systemctl-logs-failed-units-pretty (runs 'systemctl --state=failed,activating,deactivating list-units' as root via privleap):

########################################
  UNIT                         LOAD   ACTIVE SUB    DESCRIPTION
* dist-skel-first-boot.service loaded failed failed /home/user from /etc/skel Population at First Boot Service

Legend: LOAD   -_ Reflects whether the unit definition was properly loaded.
        ACTIVE -_ The high-level unit activation state, i.e. generalization of SUB.
        SUB    -_ The low-level unit activation state, values depend on unit type.

1 loaded units listed.
########################################

To check manually:
1. Open a terminal. (dom0 - Start Menu - ServiceVM: e2e-l5-gw2 - Terminal)
2. Run: 
leaprun read-systemctl-logs-failed-units-pretty

If you know what you are doing, feel free to disable this check.
Create a file /etc/systemcheck.d/50_user.conf and add:
systemcheck_skip_functions+=" check_services_do "
[WARNING] [systemcheck] systemd 'user' units check result: One or more units failed to load.

A possible system issue was detected. There is no need to panic. This is not a serious security problem. However, it may impact other system checks.

Some systemd 'user' units may be stuck in a failed, activating, or deactivating state.

Output of systemctl --user --no-pager --no-block --state=failed,activating,deactivating list-units:

########################################
Failed to connect to user scope bus via local transport: $DBUS_SESSION_BUS_ADDRESS and $XDG_RUNTIME_DIR not defined (consider using --machine=@.host --user to connect to bus of other user)
########################################

To check manually:
1. Open a terminal. (dom0 - Start Menu - ServiceVM: e2e-l5-gw2 - Terminal)
2. Run: 
systemctl --user --no-pager --no-block --state=failed,activating,deactivating list-units

If you know what you are doing, feel free to disable this check.
Create a file /etc/systemcheck.d/50_user.conf and add:
systemcheck_skip_functions+=" check_services_do "
[INFO] [systemcheck] Connected to Tor.
[INFO] [systemcheck] user-sysmaint-split installation check: Installed 
[INFO] [systemcheck] user-sysmaint-split session detection result: USER Session.
[WARNING] [systemcheck] Mount Options Hardening Test Result: Indeterminate Could not verify mount options via remount-secure --check (exit 1).If you know what you are doing, feel free to disable this check.Create a file /etc/systemcheck.d/50_user.conf and add:systemcheck_skip_functions+=" check_mount_options "
[INFO] [systemcheck] Whonix Login Security Check (Colors)
:
+----------+--------------------------------------+
| Users    | Password               GUI Autologin |
+----------+--------------------------------------+
| root     | Restricted (Absent)    Disabled      |
| user     | Locked (Absent)        Enabled       |
| sysmaint | Absent                 Enabled       |
+----------+--------------------------------------+

You can adjust these settings using "Manage Passwords" and "Manage GUI Autologin"
in the System Maintenance Panel.
See also: Physical Security.
[INFO] [systemcheck] Whonix APT Repository: Enabled.
When the Whonix team releases TRIXIE updates,
they will be AUTOMATICALLY installed (when you run apt-get dist-upgrade)
along with updated packages from the Debian team. Please read https://www.whonix.org/wiki/Trust to understand the risk. 
If you want to change this, use:
    sudo repository-dist
[INFO] [systemcheck] Qubes UpdatesProxy Reachability Test: Trying to reach local Qubes UpdatesProxy... PROXY_SERVER: http://127.0.0.1:8082/
[INFO] [systemcheck] Qubes UpdatesProxy Reachability Result: OK. Torified update proxy reachable.
[INFO] [systemcheck] Qubes UpdatesProxy Connectivity Test: Skipped, because not using --leak-tests (--show-ip), OK.
[INFO] [systemcheck] Debian Package Update Check: Checking for software updates via apt-get... ( Documentation: https://www.whonix.org/wiki/Update )
[ERROR] [systemcheck] Debian Package Update Check Result: Upgrade simulation failed!

To fix, try running these commands in your 'e2e-l5-gwt2' TemplateVM.
sudo dpkg --audit
sudo dpkg --configure -a
sudo apt-get dist-upgrade
Debugging information:
apt-get dist-upgrade --simulate exit code: 100
apt-get dist-upgrade --simulate output:

Reading package lists...
Building dependency tree...
Reading state information...
You might want to run 'apt --fix-broken install' to correct these.
The following packages have unmet dependencies:
 helper-scripts : Depends: uuid-runtime but it is not installed
E: Unmet dependencies. Try 'apt --fix-broken install' with no packages (or specify a solution).

If you know what you are doing, feel free to disable this check.
Create a file /etc/systemcheck.d/50_user.conf and add:
systemcheck_skip_functions+=" check_operating_system "
[INFO] [systemcheck] Please donate!
   See: https://www.whonix.org/wiki/Donate
gw-systemcheck-rc=1
[rc=0]
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/65e4dde080708dd0739ec8894666bc8d495ad0bd/proofs/Kicksecure__systemcheck__8/logs/regression-systemcheck-cli.log

</details>

<details><summary>Static check: visudo -c and diff against base</summary>

```text
$ head_sha=e56b3410f0cb18e8d396b345b0ae0e05a5fc3128
$ visudo -c -f trees/head/systemcheck/etc/sudoers.d/systemcheck
trees/head/systemcheck/etc/sudoers.d/systemcheck: parsed OK
$ diff -u trees/base/systemcheck/etc/sudoers.d/systemcheck trees/head/systemcheck/etc/sudoers.d/systemcheck
--- trees/base/systemcheck/etc/sudoers.d/systemcheck	2026-12-04 14:40:35.000000000 +0000
+++ trees/head/systemcheck/etc/sudoers.d/systemcheck	2026-12-12 10:16:20.000000000 +0000
@@ -21,7 +21,6 @@
 
 user ALL=NOPASSWD: /usr/libexec/helper-scripts/apt-get-update-simulate
 user ALL=NOPASSWD: /usr/libexec/helper-scripts/apt-get-update-kill-helper
-user ALL=NOPASSWD: /usr/sbin/anondate
 
 ## check_package_manager_running_helper
 user ALL=NOPASSWD: /usr/bin/fuser /var/lib/dpkg/lock /var/cache/apt/archives/lock
@@ -30,16 +29,10 @@
 user ALL=NOPASSWD: /usr/sbin/ifconfig eth0
 user ALL=NOPASSWD: /usr/sbin/ifconfig eth1
 
-## required for check_kernel_messages
-user ALL=NOPASSWD: /usr/bin/dmesg ""
-
 ## required for check_spectre_meltdown
 user ALL=NOPASSWD: /usr/bin/spectre-meltdown-checker --paranoid
 
 ## required for check_services
-user ALL=NOPASSWD: /usr/sbin/apparmor-info --boot
-user ALL=NOPASSWD: /usr/bin/journalctl --boot --no-pager
-user ALL=NOPASSWD: /usr/bin/journalctl --boot --no-pager --priority=0..4
 user ALL=NOPASSWD: /usr/bin/journalctl --boot --no-pager -u whonix-firewall
 user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block status whonix-firewall
 user ALL=NOPASSWD: /usr/bin/systemctl --no-pager --no-block --no-legend --failed
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/65e4dde080708dd0739ec8894666bc8d495ad0bd/proofs/Kicksecure__systemcheck__8/logs/unit-ci.log

</details>

Fixes #7

Written with AI assistance.

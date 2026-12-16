This pull request removes the sudoers rules for `journalctl`, `dmesg`, `apparmor-info` and `anondate` that systemcheck no longer calls.

systemcheck now reads the boot journal and the apparmor-info output through privleap's log-checker. It runs anondate only through privleap actions with fixed arguments. The old `NOPASSWD` rules were left behind. Where `user` can run sudo, they still let `user` read the full boot journal as root, which skips the log-checker filter. They also let `user` run anondate as root with any arguments.

On a default Qubes-Whonix 18 install, `user-sysmaint-split` stops `user` from running sudo at all, so these rules have no effect there.

I removed only these five rules and the stale `check_kernel_messages` comment. The other rules either still have callers, like `fuser` and `onion-time-pre-script` in the helper-scripts sudo fallback, or give `user` nothing beyond what privleap already gives. Cleaning those up is your call.

<details><summary><strong>Testing and verification</strong></summary>

I tested in a whonix-workstation-18 qube on Qubes OS 4.3.2, with systemcheck packages built from master and from this branch. I ran the checks as `user`, with `/usr/bin/sudo` temporarily set to 4755. On master, `sudo -n` ran both `journalctl --boot` commands, `apparmor-info --boot` and `anondate` as root. On this branch all four ask for a password, and the kept `systemctl status whonix-firewall` rule still runs. With this branch, `visudo -c` passes, and `systemcheck --cli` runs to the end as `user` in a Whonix-Workstation and a Whonix-Gateway qube without a sudo prompt. I didn't call the `dmesg` rule live; `sudo -l -U user` lists it on master and not on this branch. The dist-ai `systemcheck-tests` suite fails the same tests on both builds. Full results and logs are at PROOF_URL.

</details>

<details><summary>Decisive log lines</summary>

```text
# master 53be64f2
CMD: sudo -n /usr/bin/journalctl --boot --no-pager -> rc=0 | first_line: Dec 13 00:28:01 host kernel: Linux version 6.18.64-1.qubes.fc41.x86_64 ...
CMD: sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4 -> rc=0 | first_line: Dec 13 00:28:01 host kernel: ACPI: No IOAPIC entries present
CMD: sudo -n /usr/sbin/anondate --has-consensus -> rc=4 | first_line: /usr/sbin/anondate: ERROR: Cannot read consensus file: '/var/lib/tor/cached-microdesc-consensus'
# this branch
CMD: sudo -n /usr/bin/journalctl --boot --no-pager -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/journalctl --boot --no-pager --priority=0..4 -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/sbin/anondate --has-consensus -> rc=1 | first_line: sudo: a password is required
CMD: sudo -n /usr/bin/systemctl --no-pager --no-block status whonix-firewall -> rc=0 | first_line: ● whonix-firewall.service - Whonix firewall loader
```

</details>

## Mandatory Checklist

- [x] Legal agreements accepted. By contributing to this organisation, you acknowledge you have read, understood, and agree to be bound by these these agreements:

[Terms of Service](https://www.kicksecure.com/wiki/Terms_of_Service), [Privacy Policy](https://www.kicksecure.com/wiki/Privacy_Policy), [Cookie Policy](https://www.kicksecure.com/wiki/Cookie_Policy), [E-Sign Consent](https://www.kicksecure.com/wiki/E-Sign_Consent), [DMCA](https://www.kicksecure.com/wiki/DMCA), [Imprint](https://www.kicksecure.com/wiki/Imprint)

## Optional Checklist
The following items are optional but might be requested in certain cases.

- [x] I have tested it locally
- [ ] I have reviewed and updated any documentation if relevant
- [ ] I am providing new code and test(s) for it

Fixes #7

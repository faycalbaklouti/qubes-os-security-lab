Remove five `NOPASSWD` rules unused by systemcheck.

systemcheck now reads the boot journal and apparmor-info output through privleap's log-checker. It runs anondate only through privleap actions with fixed arguments. If `user` can run sudo, these rules let them bypass log-checker to read the full boot journal and run anondate with any arguments, both as root.

On Qubes-Whonix 18, these rules have no effect by default because `user-sysmaint-split` blocks sudo for `user`.

Other rules have callers or grant `user` no more than privleap does.

<details><summary><strong>Testing and verification</strong></summary>

I tested systemcheck packages from master and this branch in a whonix-workstation-18 qube on Qubes OS 4.3.2. I tested as `user` with `/usr/bin/sudo` temporarily set to 4755. On master, `sudo -n` ran both `journalctl --boot` commands, `apparmor-info --boot` and `anondate` as root. On this branch all four require a password. `systemctl status whonix-firewall` still runs. `visudo -c` passes. `systemcheck --cli` finishes as `user` without a sudo prompt in both Whonix-Workstation and Whonix-Gateway qubes. I checked `dmesg` only via `sudo -l -U user`. Only master lists the rule. The same dist-ai `systemcheck-tests` fail on both builds. Full results and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/Kicksecure__systemcheck__8-v3/README.md.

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

Written with AI assistance: AI agents found the leftover rules, wrote the commit and this description, and ran the Qubes-Whonix and CI tests, with nothing re-run by hand.

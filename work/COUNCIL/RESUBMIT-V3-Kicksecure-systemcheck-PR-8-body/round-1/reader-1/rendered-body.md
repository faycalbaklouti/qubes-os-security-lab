Remove five `NOPASSWD` rules systemcheck no longer uses.

systemcheck now reads the boot journal and apparmor-info output through privleap's log-checker. It runs anondate only through privleap actions with fixed arguments.  Where `user` can run sudo, these rules let `user` bypass log-checker to read the full boot journal as root and run anondate as root with any arguments.

On default Qubes-Whonix 18 installations, `user-sysmaint-split` blocks sudo for `user`, so these rules have no effect.

 The other rules still have callers or grant `user` no more than privleap does. 

[collapsed: Testing and verification]

[collapsed: Decisive log lines]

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

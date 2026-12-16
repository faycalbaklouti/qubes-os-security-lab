https://forums.whonix.org/t/systemcheck-fails-for-unclear-reason/21424/2

This pull request ignores clearly false positives. After that, few more "failures" are still there:
```
Mar 08 13:59:26 host augenrules[1014]: failure 1
Mar 08 13:59:26 host augenrules[1014]: failure 1
Mar 08 13:59:26 host augenrules[1014]: failure 1
```
```
Mar 08 14:05:23 host auditd[866]: Error receiving audit netlink packet (No buffer space available)
```
Those I'm not sure if they are also false positives, or actual issues.

## Changes

## Mandatory Checklist

- [x] Legal agreements accepted. By contributing to this organisation, you acknowledge you have read, understood, and agree to be bound by these these agreements:

[Terms of Service](https://www.kicksecure.com/wiki/Terms_of_Service), [Privacy Policy](https://www.kicksecure.com/wiki/Privacy_Policy), [Cookie Policy](https://www.kicksecure.com/wiki/Cookie_Policy), [E-Sign Consent](https://www.kicksecure.com/wiki/E-Sign_Consent), [DMCA](https://www.kicksecure.com/wiki/DMCA), [Imprint](https://www.kicksecure.com/wiki/Imprint)

## Optional Checklist
The following items are optional but might be requested in certain cases.

- [ ] I have tested it locally
- [ ] I have reviewed and updated any documentation if relevant
- [ ] I am providing new code and test(s) for it

Fixes #

PS what issue reference should this be? on github? AFAIK Whonix and Kicksecure uses currently forum for issue tracking, which don't have issue numbers...

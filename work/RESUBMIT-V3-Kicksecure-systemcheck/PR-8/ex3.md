## Changes

This PR cleans up dist-installer-cli a bit, and adds support for running it under "PERSISTENT mode SYSMAINT" on Kicksecure systems that have `user-sysmaint-split` installed. I tried to do this in the most straightforward way I could, unfortunately making it so that the installer can run on one account and install into another account turned out to be non-trivial.

Note that this will not work in sysmaint mode (or when using the `--user` switch) unless a sudoers config snippet is created that contain the line `Defaults:sysmaint   runcwd=*`. This is because I had to use the `-D` switch to sudo to allow me to change the current working directory for a command to run in, and as it turns out sudo prohibits the use of `-D` by default.

Note, this has not yet been tested in every possible edge case. It works well in naive cases for installing both Kicksecure and Whonix on Debian and Kicksecure, but it has not yet been "battle-tested".

## Mandatory Checklist

- [x] Legal agreements accepted. By contributing to this organisation, you acknowledge you have read, understood, and agree to be bound by these these agreements:

[Terms of Service](https://www.kicksecure.com/wiki/Terms_of_Service), [Privacy Policy](https://www.kicksecure.com/wiki/Privacy_Policy), [Cookie Policy](https://www.kicksecure.com/wiki/Cookie_Policy), [E-Sign Consent](https://www.kicksecure.com/wiki/E-Sign_Consent), [DMCA](https://www.kicksecure.com/wiki/DMCA), [Imprint](https://www.kicksecure.com/wiki/Imprint)

## Optional Checklist
The following items are optional but might be requested in certain cases.

- [x] I have tested it locally
- [x] I have reviewed and updated any documentation if relevant
- [x] I am providing new code and test(s) for it
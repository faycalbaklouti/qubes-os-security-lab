1. A malicious template RPM can make `qvm-template install` read or overwrite files in dom0, even though it doesn't run the package's scripts. The fix rejects extracted packages whose contents can't be safely checked.

2. A user installing a malicious template can lose data in their dom0 home directory or have it copied into the new template's root volume. The package needs a signature from an enabled repository unless the user disables signature verification for a local install.

3. After extraction, `extract_rpm()` rejects anything other than regular files and directories. It also rejects directories whose contents it can't list.

4. Later installation steps follow symlinks. Checking for symlinks alone would miss those inside directories that permit access by name but deny listing. All 18 current R4.3 templates from the two named repositories meet the proposed restrictions.

5. I'd check that validation runs before either affected installation step, that extraction itself is safe, and that a rejected installation cleans up properly. I'd also check whether the restrictions exclude any supported template layouts outside the two repositories surveyed.

6. “Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in the CI image without a check by hand.”

7. Yes. I'd want to see both demonstrated effects prevented on a live system, the unreadable-directory case covered, and a normal template installation succeed.

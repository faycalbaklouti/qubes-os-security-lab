# Security and disclosure

This repository is independent research on open-source Qubes OS components. It is not an official Qubes OS publication, and the advisories here are not Qubes Security Bulletins.

## Principles

- **Defensive work.** The repository contains findings, tests that show them, fixes and workarounds. It does not contain weaponised exploits or credentials.
- **Honest proof levels.** Each advisory says how its finding was shown: on the live Qubes 4.3.2 lab, in a test build of the source, or by reading source only. Each patch comes with tests that fail before the change and pass after it.
- **Hostile review.** Findings and patches were challenged by independent reviewers whose reports are published unedited in [`verification/`](verification/). Where a review refuted or downgraded a claim, the advisory says so.
- **Coordinated disclosure.** A newly found high-severity, unpatched weakness in a live Qubes isolation boundary is reported privately to the [Qubes security team](https://www.qubes-os.org/security/) before details are published.

## Reporting a problem with this repository

If something here is wrong, overstated or unsafe to follow, please open an issue. Corrections are welcome.

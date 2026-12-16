tag: [sec:low]
covers: arkenoi/qubes-win-idd-driver#10, arkenoi/qubes-win-idd-driver#11
Attacker: a compromised testbed management qube (win-idd-mgmt); it controls only the qrexec calls it sends.
Boundary: qube isolation. On main it tagged an unrelated qube win-idd-testbed and got qubes.VMShell there ("shell in e2e-l7-victim as user"), and local.WinWindowShot returned a PNG of a dom0 window (title-fallback(no _QUBES_VMNAME)).
Precondition: the optional developer testbed policy (dom0/12 or mgmt/10) is installed in dom0, plus dom0/15 and a dom0 window naming a halted testbed qube for the screenshot part; the packaged RPM installs none of it.
Shown: live on bare-metal Qubes OS 4.3.2 (qubes-core-dom0 4.3.53) with real qrexec, main vs fix (both runs, head 66b6a872 and revision 86360ad2, refuse both calls).
How common: rare. A third-party developer kit (4 stars, 1 fork) that only someone building or testing the Windows IDD driver sets up, and on purpose.
Why sec, not bug: it is a demonstrated boundary break under the Qubes threat model (a qube reaching another qube's shell and dom0 window content); rarity and opt-in status lower the priority, not the kind.
Why low, not mid: mid needs a precondition that real users commonly have; this needs an opt-in developer setup that almost nobody installs, and the screenshot half needs an extra dom0 window condition.
Low is the floor, and the r2 revision of #11 only narrows the tag rules further; it changes neither the grounds nor the tag. No maintainer label or comment exists on either item to weigh against (snapshot and live repo read 16 Dec).
Agrees with SEC-KIND-SWEEP-20261214 and SEC-KIND-XFAM (14 Dec) and the 16 Dec pre-judge's 8a check; the issue and PR titles already end [sec:low], so no retitle is needed.
Note for the revision judge: upstream main was pushed at 2026-12-16T09:02:50Z, after both verdicts; re-check the merge base before posting #11.

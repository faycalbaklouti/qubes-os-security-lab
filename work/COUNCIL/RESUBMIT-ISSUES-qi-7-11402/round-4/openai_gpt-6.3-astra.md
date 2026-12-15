BLOCKING: none

NON-BLOCKING:
- W4, T7: “Scripts that check its exit status miss the failure.” A script can also inspect the error output. | “Scripts that check only the exit status miss the failure.”
- S4, T7: “still ends with `-> Done.` and exits 0.” The update reminder follows `-> Done.` in `run.log`. | “still prints `-> Done.` and exits 0.”
- W3, W7: “Make a broken copy of the backup with the script. It writes…” | “Run the script to create `out/tar-error.bk`. In this copy, the qube's `firewall.xml` archive is a non-tar file encrypted with the backup passphrase.” Keep the numbered setup and firewall readback ([#11042](https://github.com/QubesOS/qubes-issues/issues/11042)).
- S3, T7: “so the restore gets no error to report.” The command does report errors. The worker's exit status fails to convey them to its caller. | “The restore therefore sees a successful worker exit.” Keep the separate unit-test citation and the distinction between 4.3.36 and `main` after #520 ([#11320](https://github.com/QubesOS/qubes-issues/issues/11320)).
- D3.7: The missing-chunk paragraph describes a separate test accurately, but interrupts the explanation before the fix link. | Put the #545 link immediately after the cause. Keep the separate test and its limitations below it, without implying that both failures have identical causes ([#11331](https://github.com/QubesOS/qubes-issues/issues/11331)).
- D3.2, D3.6, D3.7: Keep the six headings, release and package version, observable Expected, decisive excerpt and single fold containing both restore runs. The omitted verification runs concern a different operation. | No additional testing spoiler is needed for an issue. Retain the declared substitutions and the judge's `TRACKER_SHA` replacement convention ([#11086](https://github.com/QubesOS/qubes-issues/issues/11086), [#11298](https://github.com/QubesOS/qubes-issues/issues/11298)).
- D3.3, D4, D6: The title warning concerns an unchanged title outside this edit. The evidence supports the functional symptom without establishing a security boundary violation. | Keep the existing classification and the disclosure trailer. Retain `unknown` for the finder rather than guessing ([#9044](https://github.com/QubesOS/qubes-issues/issues/9044), [desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338)).

CHOICE: A, with the restore and control together in one fold and the published record linked. The live reproduction establishes the user-visible consequence; the unit test independently establishes the worker's exit status. B hides the comparison behind a link, and C requires an unpublished test on the affected installation ([#10819](https://github.com/QubesOS/qubes-issues/issues/10819)).

VERDICT: ready after the non-blocking changes

# EXP-U13-ver-split-dm-crypt-issue: done (JQ21-U13)

Posted: https://github.com/rustybird/qubes-split-dm-crypt/issues/6 `qvm-block-split: a failed unlock leaves the device and header disposables running [bug:low]`
Proof (new live run): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4d7914ce43197ac4257ba45940d5f390ad83c14e/proofs/rustybird__qubes-split-dm-crypt__cleanup-and-detach/README.md
No .github/ or CONTRIBUTING in the repo, README has no AI/contribution restriction; no open issues/PRs (only closed #1-#5). rustybird answered #5 warmly within a day.

What changed vs the plan: the planned text was source-inspection only. Ran it live on aws4 lab1 (Qubes 4.3.2): sanity attach+detach with the right key works; wrong key file -> exit 1, dm-device-disp* (device attached rw) and dm-header-disp* (header+ and 13-byte keyfile in /run/split-dm-crypt) keep running; detach -> "could not find dm device", both still running. Dropped the "double_detach doesn't verify DispVM" sub-claim (needs dom0 user to point detach at a non-split device; noise). Refuted claims (multi-VM --ro, paren-description) fully omitted from the issue. Ctrl-C / mistyped passphrase stated as not tried. Issue-only, one fold.
Lab qubes (e2e-jq21-src, e2e-jq21-sdvm) removed.

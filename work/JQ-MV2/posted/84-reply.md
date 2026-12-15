I cut this PR down to four small commits: the `read_line` fix, raw clipboard decoding, 64-byte QubesDB paths, and one `size < 0` check in `Msg_chan.recv` instead of a check in each of the three framings. The size caps, `start_connection` error handling and dom0-message checks are out; I asked about them in #85.

Retested over real vchan on bare-metal Qubes OS 4.3.2, `main` against this branch: `read_line` returns every line instead of `""` after the first, a clipboard message in gui-daemon's format decodes, a 64-byte QubesDB path no longer raises `Not_found`, and a length of -1 gives a clear `Failure` instead of `Invalid_argument`. `qubes-mirage-firewall` built against the branch works as a ProxyVM as before. Logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e82c0e8fc3087f0211b5ea65fa0f8423a4489e/proofs/mirage__mirage-qubes__84-mv2/README.md

Written with AI assistance.

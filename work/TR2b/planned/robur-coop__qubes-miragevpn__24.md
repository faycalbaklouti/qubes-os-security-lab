# Planned in-place edit: robur-coop/qubes-miragevpn#24

Verdict: CONTRADICTS one clause. The body does not claim a live run (it says shim harness, plainly), but a live
bare-metal run of the same code (published for #25) disproves the clause "forwards standalone non-first fragments
(`off > 0`) without reassembly": on `main` no fragment of a fragmented reply, first or later, reached the client.
The other clause ("breaks legitimate fragmented replies") is confirmed live: 0/6 delivered on `main`, 6/6 with #25.
The run did not send a lone non-first fragment, so the retraction is "not supported", not "proven impossible".

No maintainer reply on #24; nothing quoted.

## Replace (sentence 1, end)

Old:
> This breaks legitimate fragmented replies and forwards standalone non-first fragments (`off > 0`) without reassembly.

New:
> As a result, UDP replies that arrive through the tunnel as IPv4 fragments never reach the client qube.

## Replace (test line)

Old:
> Tested in OCaml 4.14 shim harness (`2/2` pre-fail -> post-pass; not built with full Mirage opam toolchain):

New:
> Tested end to end on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off) with a client qube, the unikernel built with the project's Dockerfile, and an OpenVPN 2.7.10 server qube, capturing on the server's `tun0` and the client's `eth0`. On `main` (`1028780`) the fragments leave the server but none reach the client; with #25 all arrive intact. Small UDP, DNS, ping and HTTP work on both. An earlier version of this issue also said lone non-first fragments are forwarded; the live run doesn't support that (no fragment reached the client at all), so I removed it. Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/64c342320cd1c1fe7fb9baa9aecb1cc7d9723892/proofs/robur-coop__qubes-miragevpn__25/README.md
>
> ```text
> main:  5_udp_2500B_fragmented_reply: 0/3 intact
>        5_udp_3500B_fragmented_reply: 0/3 intact
> #25:   5_udp_2500B_fragmented_reply: 3/3 intact
>        5_udp_3500B_fragmented_reply: 3/3 intact
> ```
>
> The original shim-harness diff (`2/2` pre-fail -> post-pass) is still here:

(The existing `51-qubes-miragevpn-fragment-reassembly.diff` link line and `Written with AI assistance.` stay.)

## Fold

None needed: the four lines above are the proof; the before/after capture lines are in the linked record
(`raw/out/{base,head}/run.txt`, `srv-tun0.txt`, `client-eth0.txt`).

## Source of the run

Lane L6 (L6-e2e-mirage) on perf2bm, 12 Dec 2026 10:04-10:13 UTC, published at tracker `64c3423` as the #25 proof.
Kernel sha256: base `6277142f...2af`, head `d984370d...bfb`. TR2b re-checked the raw `run.txt` and capture files.

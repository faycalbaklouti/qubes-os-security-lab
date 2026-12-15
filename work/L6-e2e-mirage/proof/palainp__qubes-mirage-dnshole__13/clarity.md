# Clarity judgement: palainp/qubes-mirage-dnshole#13

**Verdict:** The body is close to ready. The opening and the evidence are good. It has one gap that matters to `@palainp`: it never says how resolver-IP handling compares with `main`, and that comparison was the point of his port-53 review comment. Most of the fold content is boot noise. Fix the items below, then post.

## Opening

The first paragraph works. In about four lines it says what breaks on `main`: the reused-source-port bypass, then the separate spoofed-source problem. `Fixes #12` follows straight after. A maintainer gets the point before any symbols appear.

"What changes" covers ingress anti-spoofing, the inspect-before-NAT reordering, the `qubes-dnshole.sha256` update and `ocamlformat 0.27.0`. All of that is present and easy to find.

The comparison with `main` is missing, and `@palainp` will look for it first. His review said that on `main`, every TCP or UDP packet to the resolver IPs is decoded as DNS and dropped if decoding fails. Right now the table could read as a new policy, especially the "TCP: dropped with a warning" row. Proposed fixes:

- Add a `main` column to the table, or note on each row that it's unchanged:
  - ICMP: NAT, same as `main`.
  - UDP on any port: decoded as DNS, same as `main`. The only change is that the check now runs before the NAT-cache lookup, so a cached entry can't skip it.
  - TCP: dropped. In practice `main` drops it too, because the SYN has no DNS payload and fails to decode (the README results table shows this). The branch makes the drop explicit and logs a warning.
- Rewrite the TCP sentence so it doesn't read as a new restriction. For example: "TCP was already dropped in practice, because a SYN never decodes as DNS. It's now dropped explicitly, since a stateless NAT can't inspect DNS inside a TCP stream." That answers his concern that the behaviour changed.
- The rule that drops packets whose `hdr.dst` is the client's own IP raises a "why?" the body doesn't answer. Add a few words of reason, or drop the clause if it's obvious from the diff.
- The restored TODO doesn't need a mention in the body. The current head already has it.

## Visible evidence

Both proofs are visible without opening a fold:

- `3b ... ['198.51.100.99']` before, `['127.0.0.1']` after.
- The spoofed-source log line before and after.

Problems:

- **The before and after blocks show different probes.** `5a`, `5b` and `5c` appear only in the "after" block, so they look like changes this PR made. On `main` they give identical results. Either show them in both blocks, or (better) move them below and say "same on both builds", adding `5c_tcp5353_to_resolver` and one `Dropping TCP packet to DNS resolver ...` warning line from the head.
- **The "before" claim goes slightly beyond the evidence.** "the spoofed packet is forwarded" rests only on `10.137.0.250 does not exist as a client`. The captures are empty, so nothing shows the packet leaving dnshole. Word it as the README does: "the spoofed packet is processed, and the reply for `10.137.0.250` comes back to dnshole, which logs it as an unknown client".
- **The regression result is one prose sentence.** That's acceptable. Optionally, show the three `6a`/`6b`/`6c` lines once and label them "regression, identical on both builds".

## Folds

There are three folds, which is the right number: before, after, build. Their content buries the lines that matter.

- **Before and after:** about 35 lines of blkfront, qubes.db, net-xen and ARP boot logs sit around about 12 probe lines. Keep the probe output and the relevant `[WARNING]` lines, and leave the rest to the existing "Full file" link.
- **Lab names and noise to strip:**
  - The `================ DNShole PASS: base (e2e-l6-dns-base) ...` header.
  - The `"kernel": "/var/lib/qubes/vm-kernels/e2e-l6-dns-*/vmlinuz"` lines.
  - The empty `--- uplink.txt (packets leaving dnshole toward upstream) ---` header. It's empty because the capture missed the probe, and with no explanation it looks like a broken result.

  You can keep the sha256 line by itself, since it ties the run to the build.
- **Summary label:** "+ non-53 & normal-use regression" is awkward. Use something like "After: PR head 7781c7e8 (probes, port 5353/TCP checks, regression)".
- **Build fold:** the opam and duniverse output and the `ocamlfind` compile lines are noise, and so is the leading blank line. The fold proves its point in four lines: `make unikernel`, the `sha256sum` line, the hash, `CI_CHECK: SHA256 MATCHES`. Trim to those and keep the link.

## Caveats and confusing sentences

Keep every caveat, but fix how they read:

- **`netdev ingress` MAC note.** This is the most confusing sentence for `@palainp`. Placed in the middle of a pcap paragraph, it reads like a dnshole bug: uplink frames sent to its own `Eth.mac uplink`. Give it its own short paragraph. Say plainly that it was a test-NetVM workaround, applied the same way to both builds, and unrelated to this PR's change. If it is a real dnshole behaviour, consider a separate issue, and don't let it raise questions in this PR.
- **`qubes-core-dom0 4.4.1-1.l1pr1006` note.** As written it invites "why does that matter?". Add the README's half-sentence: it doesn't touch packet handling inside the PVH unikernel. Or move the note into the proof folder only.
- **Pcap timing note.** Three sentences is too long. Cut it to one: "The packet captures missed the probe (they stopped during client boot), so the results come from the probe replies and the unikernel console log." The "28-second" detail can live in the proof README.
- **Untested scope** (`--pass=true`, `--subdomains=true`, the notification popup): fine. Keep it.
- **Stale text:** the old body's line "not built with full Mirage opam toolchain" is gone, which is correct, because the new body shows a Docker build.

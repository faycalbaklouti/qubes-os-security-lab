import pathlib, sys

T = pathlib.Path(sys.argv[1])
A = 'advisories/02-outside-threat-model-worth-fixing/'
M = 'docs/audit-completion-and-submission-manifest-2026-12-11.md'
A62 = A + '62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md'
GH = 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/'


def edit(rel, pairs):
    p = T / rel
    s = p.read_text()
    for old, new in pairs:
        n = s.count(old)
        if n != 1:
            sys.exit(f'{rel}: expected 1, found {n}: {old[:90]!r}')
        s = s.replace(old, new)
    p.write_text(s)


# 1. coverage ledger linked from the README and the manifest
edit('README.md', [(
    '**None of these reports is an official Qubes Security Bulletin (QSB) or Xen Security Advisory (XSA).**',
    'Which repositories were audited, and which were not and why, is in the [coverage ledger of 12 December 2026](docs/coverage-ledger-2026-12-12.md) (369 records; nothing Qubes OS R4.3 ships is unaudited). '
    '**None of these reports is an official Qubes Security Bulletin (QSB) or Xen Security Advisory (XSA).**')])

# 2. shared-folders: newer patch closes the overlapping-grant case
edit(A + '56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md', [(
    'still allows `realpath` on the inner grant\'s authorized root to follow it; closing this design case is left to upstream.',
    'still allows `realpath` on the inner grant\'s authorized root to follow it. **Corrected 12 Dec:** the smaller patch sent as '
    '[`Rudd-O/qubes-shared-folders#29`](https://github.com/Rudd-O/qubes-shared-folders/pull/29) (refuse any share path that goes through a symlink) closes this case too: '
    'in a container harness with the real `qfsd` and dom0 code, two overlapping grants exported the outside folder before and were refused after. '
    'The [bare-metal end-to-end run](../../proofs/Rudd-O__qubes-shared-folders__symlink-escape/README.md) covered the single-grant and rename cases, not this one.')])

# 3. v4l2loopback moved on GitHub
edit('verification/verified-patches/saturation/reviews/08-gemini-review-aem-and-v4l2loopback.md', [(
    '- **Reviewer:** `gemini/gemini-4-carbon`',
    '> **Note (12 December 2026):** upstream `v4l2loopback` moved on GitHub from `umlaeute/v4l2loopback` to '
    '[`v4l2loopback/v4l2loopback`](https://github.com/v4l2loopback/v4l2loopback); the old name redirects. The review text below keeps the name it used on 4 December.\n\n'
    '- **Reviewer:** `gemini/gemini-4-carbon`')])

# 4. manifest: rows that were pending and have since been sent
edit(M, [
    ('Pending: two newer bugs (advisory 33): an archive failure for files on another filesystem, as a `[low priority]` issue with a one-line PR, and a `Pages:` title bug, as a `[low priority]` issue only; after an end-to-end run with the patched package. |',
     'Sent on 12 Dec 2026 after end-to-end runs: `QubesOS/qubes-issues#11393` with PR [`qubes-app-linux-pdf-converter#67`](https://github.com/QubesOS/qubes-app-linux-pdf-converter/pull/67) (archive failure for files on another filesystem), and issues `qubes-issues#11394` (`Pages:` title) and `qubes-issues#11397` (`--password` needs `qpdf`), all `[low priority]`. |'),
    ('Pending: one comment on `QubesOS/qubes-issues#1962` with a tested agent filter, after a live run. |',
     'Sent on 12 Dec 2026: a comment on `QubesOS/qubes-issues#1962` (comment 7649654888) with the tested agent filter (hardening; split-ssh makes no isolation promise between clients of one agent), and a separate bug, `qubes-issues#11396` with PR [`qubes-app-linux-split-ssh#3`](https://github.com/QubesOS/qubes-app-linux-split-ssh/pull/3) (key options dropped on Fedora vaults under SELinux). |'),
    ('| `qubes-pass` (1) | Pending: a `[low priority]` PR (`PassRead` exits 0 when `pass` fails), after an end-to-end run with the patched package. |',
     '| `qubes-pass` (1) | Sent on 12 Dec 2026 after an end-to-end run: [`Rudd-O/qubes-pass#16`](https://github.com/Rudd-O/qubes-pass/pull/16) (`[low priority]`, `PassRead` exits 0 when `pass` fails). |'),
    ('| `qubes-shared-folders` (1) | Pending: one PR that carries the reproducer (a subfolder request follows a symlink out of the share), after an end-to-end run with the patched package.',
     '| `qubes-shared-folders` (1) | Sent on 12 Dec 2026 after an end-to-end run: [`Rudd-O/qubes-shared-folders#29`](https://github.com/Rudd-O/qubes-shared-folders/pull/29) (a subfolder request follows a symlink out of the share).'),
    ('| `shaker` (1) | Pending: two PRs, one for `sys-git` ignoring the qrexec argument (with the reproducer) and one for the expired GitHub CLI key (with sha256 sums and fingerprints), after an end-to-end run with the patched package. |',
     '| `shaker` (1) | Sent on 12 Dec 2026 after end-to-end runs: [`unman/shaker#36`](https://github.com/unman/shaker/pull/36) (`sys-git` ignores the qrexec argument) and [`unman/shaker#37`](https://github.com/unman/shaker/pull/37) (expired GitHub CLI signing key). |'),
])

# 5. shared-memory-ring: the stock firewall crashes, it does not freeze
D = 'docs/mirage-firewall-openbsd-flip-audit.md'
P46 = '../proofs/mirage__shared-memory-ring__46/README.md'
edit(D, [
    ("We also found that mirage-net-xen's backend (used for every client vif, so also for the OpenBSD vif) spins forever if a frontend writes a bogus ring index.",
     "We also found that mirage-net-xen's backend (used for every client vif, so also for the OpenBSD vif) loops without bound if a frontend writes a bogus ring index. "
     f"**Corrected 12 Dec:** in a live run the firewall does not freeze; it runs out of memory and crashes, and its other clients lose network ([end-to-end record]({P46}))."),
    ("The loop is synchronous and never yields, so the whole unikernel freezes. That is every AppVM's network, not only the vif in question.",
     "The loop is synchronous and never yields. **Corrected 12 Dec** (this said the whole unikernel freezes): on bare-metal Qubes OS 4.3.2 the stock "
     "`qubes-mirage-firewall` allocates until Solo5 aborts (`Fatal error: allocation failure during minor GC`), the firewall domain disappears, and every AppVM behind it "
     f"loses network, not only the vif in question. This was shown for both the backend and the frontend ring; with PR #46 the bad index is refused and the firewall keeps running ([end-to-end record]({P46}))."),
])

# 6. qubes-miragevpn: retract the "standalone non-first fragments" reading
P25 = 'proofs/robur-coop__qubes-miragevpn__25/README.md'
edit(A62, [(
    '| 21 | `palainp/qubes-miragevpn` (`10287804`) | The reassembled inbound packet is discarded and the raw fragment is NATed | Functional | Shim harness |',
    '| 21 | `palainp/qubes-miragevpn` (`10287804`) | The reassembled inbound packet is discarded, so UDP replies that arrive through the tunnel as IPv4 fragments never reach the client qube. '
    '**Corrected 12 Dec:** the claim that stock code forwards standalone non-first fragments is not supported and is withdrawn; in the live run no fragment of the test replies reached the client. | Functional | '
    f'Shim harness; [bare-metal end-to-end run](../../{P25}): fragmented replies 0/6 delivered on `main`, 6/6 with [#25](https://github.com/robur-coop/qubes-miragevpn/pull/25) |')])
edit(M, [(
    '| [`robur-coop/qubes-miragevpn#24`](https://github.com/robur-coop/qubes-miragevpn/issues/24) | ingest_public discards Fragments.process reassembled packet and passes raw fragments to Nat.of_ipv4 |',
    '| [`robur-coop/qubes-miragevpn#24`](https://github.com/robur-coop/qubes-miragevpn/issues/24) | ingest_public discards Fragments.process reassembled packet and passes raw fragments to Nat.of_ipv4 '
    f'(**Corrected 12 Dec:** fragmented replies are dropped, 0/6 on `main` and 6/6 with #25 on bare metal; that lone non-first fragments are forwarded is not supported, [record](../{P25})) |')])
edit('patches/verified/ecosystem-xenstored-20261211/README.md', [(
    '| Use the reassembled packet | Shim harness | Functional |',
    f'| Use the reassembled packet | Shim harness; bare metal for #25: fragmented replies 0/6 on `main`, 6/6 with the fix ([record](../../../{P25})) | Functional |')])

# 7. qusal#148 proof in advisory 62 row 12
edit(A62, [(
    '| pytest 11 of 11; nftables load test in a network namespace | [`53`]',
    '| pytest 11 of 11; nftables load test in a network namespace; [bare-metal end-to-end run of #148](../../proofs/ben-grande__qusal__148/README.md) (main accepts `0.0.0.0/0:1-65535`, the PR refuses it; the audio qube gets `property-pre-set` on leave) | [`53`]')])
print('OK')

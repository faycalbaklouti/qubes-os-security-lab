# End-to-End Proof: arkenoi/qubes-dispvm-fetch#2

PR head tested: `76afb7860b98b67553ed4c795ea07cd170785c23` (base: `1cb87db8c9d99a9aa984a6075c7d78198fe61e3a`)

## Environment

- Host: bare-metal Qubes OS 4.3.2 dom0 (`xen_version: 4.19.6`, `6.18.64-1.qubes.fc41.x86_64`, KSM off in dom0)
- Packages: `qubes-core-dom0-4.3.53-1.fc41.noarch`, `python3-qubesadmin-4.3.36-1.fc41.noarch`
- Disposables: real unnamed disposables spawned from throwaway `fedora-44-xfce` and `debian-13-xfce` DispVM templates (`git 2.47.3`, `git-http-backend`)

## Results

| Scenario | Stock (`1cb87db`) | PR #2 (`76afb78`) |
|---|---|---|
| Compromised disposable adds `planted-extra.txt` alongside SHA-256-matched `artifact.txt` in `--file --sha256` mode | `SHA-256 verified in dom0`; wrote both `artifact.txt` and `planted-extra.txt` (`rc=0`) | `REJECTED: unexpected archive entry in --file mode: planted-extra.txt`; 0 files written (`rc=1`) |
| Clean disposable `--file --sha256` download | Verified and extracted 1 file | Verified and extracted 1 file (matching SHA-256) |
| Clean disposable `--git` smart-HTTP clone (`git-http-backend`) | Cloned repository into dom0 | Cloned and unpacked repository into dom0 (`rc=0`) |

## Scope Not Covered

External public HTTPS remotes were not contacted because the bare-metal test host runs isolated throwaway qubes without WAN access; real HTTP and `git-http-backend` smart-HTTP servers inside throwaway qubes exercised the full `curl`, `git clone`, `tar`, qrexec stream, and dom0 extraction path.

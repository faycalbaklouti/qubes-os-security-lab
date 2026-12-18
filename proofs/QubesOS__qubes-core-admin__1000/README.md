# qubes-core-admin#1000: disposables keep their inherited firewall after a qubesd restart (first live test)

Untrusted software in a named disposable controls only that disposable, and the firewall qube should still enforce the rules that the user set on the disposable template. With the stock package, a disposable has no `firewall.xml` of its own, so after a qubesd restart it lists `accept`, the default rule, instead of the template's rules. The precondition is a disposable template with firewall rules, and a qubesd restart while its named disposable exists. In this live test on Qubes OS 4.3.2 on 12 December 2026, the template had the single rule `drop`. With the stock package, the named disposable then started with `accept` in its firewall qube, and its 3 pings got out. With the pull request both disposables kept `drop`, and no ping got out. The logs are [`logs/before-stock.txt`](logs/before-stock.txt) and [`logs/after-pr1000.txt`](logs/after-pr1000.txt).

The pull request is [QubesOS/qubes-core-admin#1000](https://github.com/QubesOS/qubes-core-admin/pull/1000), opened on 4 December 2026 for [QubesOS/qubes-issues#11318](https://github.com/QubesOS/qubes-issues/issues/11318). This record tested its head then, `50ef69c4f4054eda0b85b16f1230fd767728b5b7`, as a release4.3 backport. A revised commit was tested live on 14 December 2026 in [another record](../QubesOS__qubes-core-admin__1000-r2/README.md). After a review by ben-grande on 16 December 2026, the pull request has two commits, a fix and a test, and the [record of the current version](../QubesOS__qubes-core-admin__1000-r3/README.md) describes it.

## Result

| Disposable template with the rule `drop` | Stock 4.3.53 | With #1000 |
|---|---|---|
| `firewall.xml` of both disposables | missing | present |
| `qvm-firewall list` of both after a qubesd restart | `accept` | `drop` |
| rule in the firewall qube, named disposable | accept | drop |
| pings out of the named disposable, 3 sent | 3 | 0 |

The first two rows hold for the named disposable and for an unnamed one from `qvm-run --dispvm`. The rule in the firewall qube is the QubesDB entry `0000 = action=accept` on stock and `0000 = action=drop` with the PR. The last row counts the echo requests that left the firewall qube, and the named disposable got 3 replies on stock and 0 with the PR.

<details><summary>Stock: after the restart both disposables list accept, and the named one's pings get out</summary>

From [`logs/before-stock.txt`](logs/before-stock.txt), lines 32 to 44:

```text
### after qubesd restart  [2026-12-12T14:44:59Z]
  e2e-l4-n10:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -
  disp5802:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   accept  -     -         -        -               -          -       -

### start the named disposable and check enforcement  [2026-12-12T14:44:59Z]
    QubesDB in e2e-l4-fws /qubes-firewall/10.138.28.234/:
      0000 = action=accept
      policy = drop
    PROBE e2e-l4-n10 -> 10.137.0.23: 3 received, echo requests leaving e2e-l4-fws: 3
```

</details>

<details><summary>With #1000: both disposables keep drop, and no ping gets out</summary>

From [`logs/after-pr1000.txt`](logs/after-pr1000.txt), lines 32 to 44:

```text
### after qubesd restart  [2026-12-12T14:55:35Z]
  e2e-l4-n10:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -
  disp8223:
NO  ACTION  HOST  PROTOCOL  PORT(S)  SPECIAL TARGET  ICMP TYPE  EXPIRE  COMMENT
0   drop    -     -         -        -               -          -       -

### start the named disposable and check enforcement  [2026-12-12T14:55:36Z]
    QubesDB in e2e-l4-fws /qubes-firewall/10.138.38.103/:
      0000 = action=drop
      policy = drop
    PROBE e2e-l4-n10 -> 10.137.0.23: 0 received, echo requests leaving e2e-l4-fws: 0
```

</details>

In the logs the named disposable ends in `n10`, its disposable template in `d10`, and the firewall qube in `fws`.

## Normal use

With either package, a named disposable from a template without firewall rules gets no `firewall.xml`, and all 3 echo requests left the firewall qube. It got 2 replies on stock and 3 with the PR.

`qvm-backup` and `qvm-backup-restore` of the named disposable worked with both packages on a bare-metal Qubes OS 4.3.2 host, and the restored disposable listed `drop`. With the PR its `firewall.xml` is part of the backup and was restored, and on stock it had none ([`logs/regression-backup-restore-baremetal.txt`](logs/regression-backup-restore-baremetal.txt)). Restoring into a running qubesd gave `drop` on stock too, because the restored disposable picked the rules up again. The backup and restore step of `sadmin.sh` failed on both packages, because it passed wrong options to `qvm-backup-restore`. So it was run again with the same RPMs on bare metal, with [`logs/s1000br.sh`](logs/s1000br.sh). KSM was off there, though nothing in this check depends on timing or memory.

## How it was tested

The tested commit is the PR head `50ef69c4f4054eda0b85b16f1230fd767728b5b7`, cherry-picked onto `v4.3.53` as `f43d92d3ede0d3ad692490021f7a1384f7486c6b`. The runtime change in `qubes/vm/dispvm.py` is identical to the PR head. The test file kept its 4.3 version because of an unrelated context conflict ([`backport-equivalence.txt`](backport-equivalence.txt)).

The backport was built as `qubes-core-dom0-4.3.53-1.l4pr1000.fc41.noarch.rpm`, installed with `rpm -Uvh`, and qubesd was restarted. The signed stock `qubes-core-dom0-4.3.53-1.fc41` served for the "before" run and was installed again afterwards ([`logs/package-swaps.txt`](logs/package-swaps.txt)). The script is [`logs/sadmin.sh`](logs/sadmin.sh), case `1000`, with the driver [`logs/runadmin.sh`](logs/runadmin.sh).

Qubes OS 4.3.2 ran as a KVM guest with KSM on in the host, and this functional test doesn't depend on timing or memory. The guest had Xen 4.19.6 and dom0 kernel 6.18.64-1, and the dom0 boot_id was `7f0f933a`. The throwaway qubes were an upstream qube, a firewall qube running `qubes-firewall` with the stock agent 4.3.48, a disposable template, a named disposable, and an unnamed disposable from `qvm-run --dispvm`.

## Not covered

- `main` itself was not run, because it needs a 4.4 dom0.

## Files

| File | What it holds |
|---|---|
| [logs/before-stock.txt](logs/before-stock.txt), [logs/after-pr1000.txt](logs/after-pr1000.txt) | the runs with the stock package and with the PR |
| [logs/regression-backup-restore-baremetal.txt](logs/regression-backup-restore-baremetal.txt), [logs/s1000br.sh](logs/s1000br.sh) | the backup and restore check on bare metal, and its script |
| [logs/package-swaps.txt](logs/package-swaps.txt), [logs/rpm-SHA256SUMS](logs/rpm-SHA256SUMS), [logs/SOURCE_COMMIT](logs/SOURCE_COMMIT) | the package swaps, the RPM checksums and the tested commit |
| [logs/admin-1000.log](logs/admin-1000.log) | the full run log |
| [logs/sadmin.sh](logs/sadmin.sh), [logs/runadmin.sh](logs/runadmin.sh), [logs/admin-swap.sh](logs/admin-swap.sh), [logs/lib.sh](logs/lib.sh) | the scripts |
| [backport-equivalence.txt](backport-equivalence.txt) | the comparison of the backport with the PR head |
| [traces.md](traces.md), [tested-paragraph.md](tested-paragraph.md) | the runs as folds, and the test summary written for the PR description |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.

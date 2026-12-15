A compromised qube can write files into dom0 that the user didn't ask for, when the user copies a folder or Salt formula from it with qubes-os-helper. The qube controls the tar stream and the formula list that it returns over `qvm-run`. The helper unpacks that stream in dom0, into the home directory by default or, when it copies a formula, as root under `/srv/salt`. This affects only users who run the helper in dom0 and copy from a qube that could be compromised. I showed it with the helper at 53da352 on bare-metal Qubes OS 4.3.2 and a live qube. The helper created a FIFO from the qube's archive in dom0 and accepted `_grains` and `_modules` as formula names.

Copied as formulas, `_grains` and `_modules` land in the directories where Salt keeps custom modules ([Salt docs](https://docs.saltproject.io/en/latest/topics/grains/index.html)). After the next sync, Salt runs those grains modules as root whenever `qubesctl` runs in dom0. A highstate syncs them before it applies any state, also with `test=True` ([Salt source](https://github.com/saltstack/salt/blob/7377fec4eecaca9d80531f95fd22e8171a49787a/salt/state.py#L5152)). Every update of the qubes-mgmt-salt-base package syncs them too ([spec](https://github.com/QubesOS/qubes-mgmt-salt-base/blob/1e7a3401260365e2943b072875a7d4ef9e3d8252/rpm_spec/qubes-mgmt-salt-base.spec.in#L32-L35)). The "Test (dry run)" button of the helper applies one formula and doesn't sync them. I took this part from the Salt documentation and source and didn't run it.

A harness that runs the real helper code against a fake `qvm-run` showed two more cases. Files from the stream were unpacked next to the requested one, and setuid bits survived when tar ran with sudo ([write-up](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d5e14768315d1c8615e28c618deedc69df83234e/advisories/02-outside-threat-model-worth-fixing/64-HIGH-COMMUNITY-qwt-ng-arkenoi-qubes-os-helper-and-liteqube.md)).

#2 fixes this. Its description shows the live runs before and after.

<details><summary>Live run with the helper at 53da352 (excerpt)</summary>

```text
Date (UTC): 2026-12-12T09:18:18Z
Host: bare-metal Qubes OS 4.3.2 dom0
qubes-core-dom0-4.3.53-1.fc41.noarch
tar-1.35-4.fc41.x86_64
Stock base SHA:   53da352311b1644cb6a540229494e5bfd26d3c6c
[stock] TEST 1 detect_formulas over qvm-run -> names=['_grains', '_modules', 'my-valid-formula', 'top.sls'] err=None
[stock] TEST 2 FIFO archive extract -> rc=0 fifo_in_dom0=True stderr=''
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/41efbb3e61bc0c9a6e5d60f65746ea62d8547461/proofs/Gizooyx__qubes-os-helper__2/trace-before-stock.log

</details>

Models used: finding by unknown, verification by unknown and Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.

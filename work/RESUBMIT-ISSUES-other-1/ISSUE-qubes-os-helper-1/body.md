A compromised qube can write files into dom0 that the user didn't ask for, when the user copies a folder or Salt formula from it with qubes-os-helper. The qube controls the tar stream and the formula list that it returns over `qvm-run`. The helper unpacks that stream in dom0, into the home directory by default or, when it copies a formula, as root under `/srv/salt`. This affects only users who run the helper in dom0 and copy from a qube that could be compromised. I showed it on bare-metal Qubes OS 4.3.2 with a live qube: the helper created a FIFO from the qube's archive in dom0 and accepted `_grains` and `_modules` as formula names.

Copied as formulas, `_grains` and `_modules` end up in the directories where Salt keeps custom modules. The next highstate or `saltutil.sync_all` installs them, and Salt then runs grains modules as root in dom0 ([Salt docs](https://docs.saltproject.io/en/latest/topics/grains/index.html)). The highstate code in Salt syncs them before it looks at `test=True`, so a dry-run highstate installs them too. Qubes also runs `saltutil.sync_all` whenever the qubes-mgmt-salt-base package is updated. The "Test (dry run)" button of the helper applies one formula and doesn't install them. This part comes from the Salt documentation and source, and I didn't run it.

A harness that runs the real helper code against a fake `qvm-run` showed two more cases. Files from the stream were unpacked next to the requested one, and setuid bits survived when tar ran with sudo ([write-up](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d5e14768315d1c8615e28c618deedc69df83234e/advisories/02-outside-threat-model-worth-fixing/64-HIGH-COMMUNITY-qwt-ng-arkenoi-qubes-os-helper-and-liteqube.md)).

#2 fixes this. Its description shows the live runs before and after.

Models used: finding by unknown, verification by unknown and Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5.

Written with AI assistance.

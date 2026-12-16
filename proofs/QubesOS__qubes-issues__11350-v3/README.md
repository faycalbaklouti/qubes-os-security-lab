# qubes-issues#11350: the evidence behind the issue text

The disk of the published Arch Linux template holds the secret half of its pacman master key, and anyone can copy that key out of the public template RPM. This page shows the evidence behind each claim of [QubesOS/qubes-issues#11350](https://github.com/QubesOS/qubes-issues/issues/11350) and lists the model for each step of that text. The full record of the test run is [proofs/QubesOS__qubes-issues__11350](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-issues__11350/README.md).

## What the run shows

The run of 12 Dec 2026 used Qubes OS 4.3.2 on physical hardware. The template was the published R4.3 build `qubes-template-archlinux-4.3.0-202608190001`, installed with `qvm-template`. "Before" is the template as published, "after" is after the re-key commands from the issue's [first comment](https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7547642774) and a restart of the template.

| Check | Before | After |
|---|---|---|
| secret key file on disk | one file of 3789 bytes | none |
| master key of pacman | the key from the RPM | a new key |
| package signed with the copied key | installed | refused |
| package signed with an unrelated key | refused | refused |
| official Arch package | `Good signature` | `Good signature` |

`pacman-key --finger pacman@localhost` gave `3FF9 24EE A035 1AFC 5418 560C 1EFE B636 D533 71BA` before the re-key, the same key as in the RPM. The test packages came from a local repository with `SigLevel = Required`, which stood in for a mirror the attacker controls. The key was copied from the public RPM on another machine, as the record's "How it was run" section describes.

Key lines of [run11350.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a18ea57333890d8027991ad04661aba2d8d53831/proofs/QubesOS__qubes-issues__11350/run11350.log):

```text
# template as published
$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
   130826      4 -rw-------   1 root     root         3789 Aug 19 00:07 /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d/88F86644797BFA44B3B740C4E0B2C31590A66331.key
$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-leaked-key-test
installing tr2a-leaked-key-test...
rc=0
# after the re-key commands and a restart
$ find /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d -type f ! -name README -ls
$ pacman --config /etc/pacman-tr2a.conf -S --noconfirm tr2a-leaked-key-test
error: database 'tr2a' is not valid (invalid or corrupted database (PGP signature))
rc=1
```

## The other claims

- Cause: the build calls the helper that mounts the keyring ramfs without the chroot path ([arch-chroot-lite#L82](https://github.com/QubesOS/qubes-builder-archlinux/blob/f077e5ea333915223cfb546d13b72785774976bd/scripts/arch-chroot-lite#L82)). An Arch Linux maintainer [confirmed in the issue](https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7584528188) that commit f077e5e introduced this. That commit is dated 4 January 2021.
- Which templates: only the R4.3 build above was installed and booted. Other builds made since f077e5e can have such a key because of the same cause. This page claims no result for them.
- HTTPS: the template's Qubes repository is configured with an `https://` address ([archlinux-qubes-repo-4.3-current.conf](https://github.com/QubesOS/qubes-builder-archlinux/blob/02f6d3b47785f9bb79a0ccab7f2cb507cc016f39/repos/archlinux-qubes-repo-4.3-current.conf)).
- Fixes: [QubesOS/qubes-builder-archlinux#83](https://github.com/QubesOS/qubes-builder-archlinux/pull/83) for new builds and [QubesOS/qubes-core-agent-linux#712](https://github.com/QubesOS/qubes-core-agent-linux/pull/712) for installed templates. Each has its own test record, linked from the full record.

## Not covered

- App qubes based on the template.
- `pacman -Syu` after re-keying, because the test template had no network.

Models used: finding not recorded; live test run of 12 Dec by Claude Opus 5.5; review of the first issue text by Claude Opus 5.5; earlier issue texts by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon; issue text of 16 Dec by Claude Opus 5.5; plan critique, cuts and reader test of that text and its title by GPT 6.3 Astra; this page by Claude Opus 5.5. The steps up to the earlier issue texts come from our attribution record of the lane transcripts.

Written with AI assistance: the AI ran the tests, wrote this page and checked each quoted line against the linked logs, and no person re-ran the tests by hand.

<!-- models: QubesOS/qubes-issues#11350 -->
## Models used for each step of QubesOS/qubes-issues#11350

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json) |
| verification | Claude Opus 5.5 (12 Dec live run) |
| review | Claude Opus 5.5 (first issue text) |
| earlier text | Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon |
| text | Claude Opus 5.5 (prose_writer.py, writer gate; Fable 5.2 access constrained), required-fact restorations and the 16 Dec hold fixes by Claude Opus 5.5 |
| plan critique | GPT 6.3 Astra (round 2) |
| cuts | GPT 6.3 Astra (cut and reader, rounds 1 and 3) |
| proof page | Claude Opus 5.5 |
<!-- /models: QubesOS/qubes-issues#11350 -->

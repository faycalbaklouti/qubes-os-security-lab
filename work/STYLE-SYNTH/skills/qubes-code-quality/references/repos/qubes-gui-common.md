# qubes-gui-common

| | |
|---|---|
| Family | `qrexec-ipc` ([family guide](../families/qrexec-ipc.md)) |
| Languages | C |
| Test | none here; build and run the consumers (qubes-gui-daemon, qubes-gui-agent-linux, the Windows GUI agent) |
| Lint | none in CI |
| Reuse | the existing protocol structs and constants; protocol changes are versioned |
| Fixtures | none |

## 1. What it is

Shared C headers for the Qubes GUI protocol: `include/qubes-gui-protocol.h` defines the messages, limits and protocol version that the gui-agent in a qube (Linux and Windows) and the gui-daemon in dom0 or the GUI qube both build against, and `include/qubes-xorg-tray-defs.h` holds XEMBED and tray constants. There is no code to run; a change here is a protocol change for every agent and daemon. Package version 4.4.0, protocol version 1.9, at the commit read (`f8237f6`, 10 Nov 2026).

## 2. Code style

- Header-only C, 4-space indent, fixed-width fields (`uint32_t`) in every wire struct, each struct marked `__attribute__((may_alias))` (`include/qubes-gui-protocol.h:189-283`). MSVC builds define `__attribute__` away (`:64-67`), so keep GNU-only syntax inside that pattern.
- Protocol versioning has a fixed recipe: bump `QUBES_GUID_PROTOCOL_VERSION_MINOR` (`:73`), add a `QUBES_GUID_MIN_<FEATURE>` macro with the first version that supports it (`:76-92`), and add an entry under "Protocol version history" (`:30-62`). marmarek added the history because it is "more formal process and it's easier to process and reason about" ([#22](https://github.com/QubesOS/qubes-gui-common/pull/22)).
- Untrusted lengths: `struct msg_hdr` keeps `untrusted_len` with the comment "NEVER trust this field!" (`:141-150`); the daemon derives sizes from the message type, not from the agent.
- Old peers keep working: keep an old limit when old protocol versions use it and add a new constant ([#28](https://github.com/QubesOS/qubes-gui-common/pull/28); `MAX_CLIPBOARD_SIZE` for protocol 1.7 and older stays next to `MAX_CLIPBOARD_BUFFER_SIZE`, `:95-103`).
- Comments state units, byte order and direction: size math written out (`MAX_CLIPBOARD_IMAGE_WIDTH * MAX_CLIPBOARD_IMAGE_HEIGHT * 4`, `:112-114`), byte order and the trailing data field documented ([#30](https://github.com/QubesOS/qubes-gui-common/pull/30)), and which side sends a message ("Agent -> Daemon", [#27](https://github.com/QubesOS/qubes-gui-common/pull/27)).
- Minimal syntax: "This doesn't need parenthesis." ([#20](https://github.com/QubesOS/qubes-gui-common/pull/20)). Lines p95 77; long lines are comments.
- Expose as little as possible to the qube: flags that tell a qube whether an event was emulated were questioned ([#12](https://github.com/QubesOS/qubes-gui-common/pull/12)); a cursor that hides the pointer was called "a risky thing to allow by default" ([#7](https://github.com/QubesOS/qubes-gui-common/pull/7)).

## 3. Tests and CI

- `.gitlab-ci.yml` includes only the shared devel templates: the package build for host fc41 and the VM distributions. Nothing compiles the header against a consumer in this repository.
- The real test is the consumers: qubes-gui-daemon, qubes-gui-agent-linux and the Windows gui agent must build and work with the change. On a protocol PR marmarek wrote: "I'll merge it only after no-data MSG_WINDOW_DUMP_ACK is proven (via working implementation in agent/daemon) to be enough." ([#23](https://github.com/QubesOS/qubes-gui-common/pull/23)).
- Companion PRs are expected and can be tested together: CI of daemon and agent PRs fails until the header PR is merged, and the openQA machinery builds several dependent PRs at once ([#23](https://github.com/QubesOS/qubes-gui-common/pull/23)).
- Locally: build the daemon and agent with `-I` pointing at the changed `include/`, then run a GUI session in a test qube.

## 4. Packaging

- `rpm_spec/gui-common.spec.in` is `BuildArch: noarch` (`:33`), plus `debian/` and `archlinux/PKGBUILD.in`; `.qubesbuilder` exports both headers to the Windows build.
- `version` (4.4.0) and `debian/changelog` change only in Marek's `version X.Y.Z` commits (2 of 2 since Dec 2024): "Please keep the version file unchanged" ([#28](https://github.com/QubesOS/qubes-gui-common/pull/28)). The package version is separate from the protocol version in the header, which a protocol PR does bump.

## 5. Commits

Window 2024-12-14..`f8237f6`: 10 non-merge commits, 2 version bumps, 1 AI-generated README excluded, leaving 7; all-time (2016-2026) 64 such commits.
- Subjects: in the window all 7 use `component: lowercase summary` (`gui-protocol:` 5, `ci:` 2), median 47, p90 55 chars. All-time: median 31.5, p90 50; 38% prefixed, the rest capitalized sentences ("Document changes in v1.7", "Actually bump protocol version to 1.7").
- Bodies: 5 of the 7 recent commits contain only the bare issue line `QubesOS/qubes-issues#9833`; one explains the numbers in three lines ("The buffer is width * height * 4, one byte per RGBA channel.", `f592b8d`).
- References: bare `QubesOS/qubes-issues#N` lines (9 all-time) far outnumber `Fixes` lines (2).
- Granularity: a protocol feature lands as several small commits on one branch (7 commits in [#30](https://github.com/QubesOS/qubes-gui-common/pull/30)).

## 6. PR descriptions

All merged PRs by human authors (n=19 all-time; n=6 since 2023).
- Visible words: median 6, p75 10, p90 18 all-time (since 2023: median 6.5). 21% empty; no headings, bullets or folds; 32% link a qubes-issue.
- Examples: [#30](https://github.com/QubesOS/qubes-gui-common/pull/30) (7 commits, protocol 1.9) has only `QubesOS/qubes-issues#9833` as its body. [#28](https://github.com/QubesOS/qubes-gui-common/pull/28) adds one sentence: "Also making the clipboard buffer size to be user configurable on the GUI daemon side (xside)." [#20](https://github.com/QubesOS/qubes-gui-common/pull/20) says "No change in wire protocol. See commit messages for details."
- The explanation lives in the header (history entry and comments) and the commit messages, not the PR body.
- Closed without merge (8): build-system branches, a new message judged unnecessary ([#11](https://github.com/QubesOS/qubes-gui-common/pull/11)), event flags that would tell the qube too much ([#12](https://github.com/QubesOS/qubes-gui-common/pull/12)), packaging made obsolete by builder v2 ([#14](https://github.com/QubesOS/qubes-gui-common/pull/14)).

## 7. What reviewers ask for

26 maintainer comments on other people's PRs (marmarek 24, DemiMarie 2).
- Correct size math and limits: "isn't `* 4` missing here?" ([#30](https://github.com/QubesOS/qubes-gui-common/pull/30)); allow `0` so a qube can be blocked from sending images before policy runs ([#30](https://github.com/QubesOS/qubes-gui-common/pull/30)).
- Compatibility: keep constants old peers depend on and add new ones ([#28](https://github.com/QubesOS/qubes-gui-common/pull/28)); spell out behaviour changes for old agents ([#28](https://github.com/QubesOS/qubes-gui-common/pull/28)).
- Security of the protocol surface: no feature that lets a qube mislead the user about the pointer ([#7](https://github.com/QubesOS/qubes-gui-common/pull/7)); no extra information to the qube ([#12](https://github.com/QubesOS/qubes-gui-common/pull/12)).
- Matching daemon and agent changes before merge ([#12](https://github.com/QubesOS/qubes-gui-common/pull/12), [#23](https://github.com/QubesOS/qubes-gui-common/pull/23)).
- Precise documentation of direction, byte order and data layout ([#27](https://github.com/QubesOS/qubes-gui-common/pull/27), [#30](https://github.com/QubesOS/qubes-gui-common/pull/30)).
- Package version untouched ([#28](https://github.com/QubesOS/qubes-gui-common/pull/28)).

## 8. Avoid

- Changing an existing struct layout, message number or limit that released agents or daemons use.
- A protocol change without the version bump, `QUBES_GUID_MIN_*` macro and history entry.
- Sending a header PR without the agent and daemon PRs that use it ([#23](https://github.com/QubesOS/qubes-gui-common/pull/23)).
- Editing `version`; long PR bodies (repo p90: 18 words).

## 9. Sources

- Commit read: `f8237f662f1b` (main, 10 Nov 2026); CI templates QubesOS/qubes-continuous-integration `47b178b`.


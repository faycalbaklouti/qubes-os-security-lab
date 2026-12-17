# BawdyAnarchist/quBSD: norms measured from the repository (15 Dec 2026)

There is no repository guide for quBSD in the code skill, so these facts come from the repository itself (blobless clone of `main` 54b18b3).

- quBSD is a FreeBSD jail and bhyve compartmentalisation system, mostly POSIX shell under `usr/local/`. One maintainer writes nearly all of it: 1,228 commits as "Charlie Root" and 539 as "Bawdy", both `<email>`. There are 2 commits by one outside contributor (Irem Kuyucu, PR #11).
- The C code is in `c_code/`: `xephyr-xclip.c` (the Xephyr clipboard broker, 875 lines) and the older `qubsd_xclip.c` (i3 tool, no modifier tracking). A spec for the broker is `c_code/xephyr-xclip-spec.md`. The broker's history has two commits: 605900a (2025-07-28, "Clipboard broker between Xephyr sessions", then `xephyr_xclip.c`, release branch sets the flags to 0) and 7f33a8b (2025-08-01, "Bug fixes and script rename", a 79% copy as `xephyr-xclip.c` that moved the flags into `g_clip` and sets them to 1 on release).
- No CI: no `.github/`, `.gitlab-ci.yml` or `.cirrus.yml`. No tests for the C code. `usr/local/libexec/qubsd/staged/qb-test` is an unrelated staged shell tool.
- Build: by hand, with the commands in the header of `xephyr-xclip.c`, debug `cc -DDEBUG -Wall -Wextra -Werror -std=c11 -g -I/usr/local/include xephyr-xclip.c -L/usr/local/lib -lX11 -lXi -lXfixes -o xephyr-xclip`, release `cc -O2 -pipe -Wall -Wextra -std=c11 ...`. `Install/` doesn't build it.
- C style in the file: 4-space indent, K&R braces, `//` comments aligned at the right of the line, the two state structs named `g_clip` and `g_keys` (other globals have no prefix), one-line `if` bodies without braces.
- Commit subjects (1,769 non-merge commits): free-form sentences, 1,203 capitalised and 550 lowercase, 4 to 581 characters, median 37. 5 subjects carry a `Word:` prefix (4 "Bugfix:" or "bugfix:", 1 "Overhaul:"); none uses a component prefix such as `file:`. No commit has a body (0 of 1,769); long subjects carry the explanation.
- PRs: one merged outside PR (#11, two commits "Add .gitignore" and "Delete swap and binary files"), merged with a merge commit ("Merge pull request #11 from sausagenoods/main"). So PR commits land in history as written.
- The maintainer fixed most of our issue #13 and the old #14 in their own commits on 12 Dec (ac75170..ff1a077), without comments on GitHub.

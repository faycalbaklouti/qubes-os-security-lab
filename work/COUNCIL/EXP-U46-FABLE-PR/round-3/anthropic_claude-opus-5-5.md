BLOCKING: none

NON-BLOCKING:
- The code comment at lines 327-329 joins two separate points with a comma splice and then a semicolon (S6): "links its database to a file in the same directory, no other symlink is expected; the first three checks keep link and target inside tmp_dir". C2.4 asks for comments that say why, and one statement per sentence reads better there. | Replace it with: `# repo-add (Arch) links its database to a file in the same directory.` / `# No other symlink is expected. The first three checks keep link and` / `# target inside tmp_dir.`
- The checker flags "An artifact with any other symlink is refused." in the commit body as an agentless passive (S3). The artifact is the topic of that sentence, so S3 allows the passive. No change is needed, but if you rewrite it, name the actor: | "The API refuses an artifact with any other symlink."
- The checker warns that the `api:` prefix is unknown for this repository. The repository guide lists `api:` among the prefixes in use (openqa-tests-qubesos.md section 5: "`api:`, `windows:`, `setup-video:`"), so the warning is wrong. | Keep the prefix and record that sentence in the lane note.
- The body has 12 lines, while this repository's bodies are typically 2-3 lines (norms section 5). Every sentence carries a fact a maintainer needs for a security change: who controls the input, both effects, the fix, why it's narrow, and the change in modes and times. Don't trim it for the commit. | In the PR text, put the precondition (an allow-listed repository plus a maintainer's `openQArun`) and the verification there, not in the commit (D2.8).

CHOICE: n/a. The artifact offers no options. It implements option C from the plan, which matches the maintainers' preference for a narrow allow-list over a resolver (omeg, https://github.com/QubesOS/qubes-core-agent-windows/pull/21). It also matches the file's own allow-list style, and replacing two duplicated blocks with one helper follows Marek's removal of redundant code (https://github.com/QubesOS/openqa-tests-qubesos/pull/3).

Round-2 blocking points, checked against tree 9466aaec:
- **GPT 1, a regular file named `repo`:** fixed in the code that owns the state, with no new branch. The rename source `tmp_dir/repo/` with the trailing slash raises `NotADirectoryError`, the same exception `main` raises. The function-check row "repo is a regular file" and `rename-and-bounded-read.log` (lines b and c) show it.
- **GPT 2, unbounded read of a link target:** fixed with `member.read(4096)`. The process's peak memory (max RSS) stays at 19480 kB before and after reading a 512 MiB member, and the 300-byte and 64 MiB cases are refused.
- **GPT 3, no proof on openQA:** supplied for this exact tree, and the tree hash is in the log header.
  - The three real archives give identical content and type/mode/target hashes on main, on the fix and on the revert.
  - The Arch `qubes-test.db` links are kept and nginx serves them.
  - The queued `api-command-*` file stays in place.
  - Crafted archives get HTTP 500, nothing is published or scheduled, and no staging directory is left behind.
- **Other changes for real archives:** none found. The function check shows 0 differences on all 6 real archives. The only difference in the openQA stack is the empty `repo/` directory that main leaves and the fix no longer creates, which no test reads.

Trade-offs, and the side maintainers would choose:
- **zipfile instead of unzip:** files get the service umask instead of the stored modes, and the current time instead of the stored times. The real archives give the same modes either way, and the commit states the change. Maintainers would take zipfile, because the server stops running unzip on PR input and needs no search after extraction.
- **Raising (HTTP 500) instead of answering 400:** this is how every failure after the parameter checks already behaves in this file. Maintainers would keep it.
- **Trailing-slash rename instead of an explicit `isdir` check:** it needs no new branch and it has a comment. They'd accept it.
- **An existing empty build directory from the same minute now gets replaced:** this is a recorded, minor difference. They wouldn't add a guard for it.
- **No limit on decompressed size:** main has no limit either, so this is out of scope.

VERDICT: ready after the non-blocking changes

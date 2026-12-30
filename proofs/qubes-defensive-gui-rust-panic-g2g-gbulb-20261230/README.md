# Defensive fixes for four Qubes OS components

This directory has fixes for small bugs in four repositories: 20 fix patches and 5 test patches, one patch file per commit. The Rust workspace has its own unit tests, so its new tests are separate commits. The other three repositories have no test suite, so the directory `harnesses/` has programs that run the real code with stand-ins for Xen, GitLab and the browser. For every repository the checks fail on the base commit and pass with the fixes. Nothing here has been sent upstream.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| QubesOS/qubes-gui-rust | The reader of a connection runs at full speed when a peer sends the header of an unknown message and then stops, and a daemon accepts unknown message types | Return to the caller after discarding, and fail a daemon connection on an unknown type |
| QubesOS/qubes-gui-rust | The daemon skips version negotiation, ends up with version 0.7, can block while it answers, and reconnects as a server | Start in the negotiation state, keep the major number, wait for room, reconnect as a client |
| QubesOS/qubes-gui-rust | `Event::parse()` panics on a `MSG_UNMAP` and drops `MSG_CONFIGURE` and `MSG_WINDOW_DUMP_ACK` | Ignore the unmap, return the configure and add `Event::DumpAck` |
| QubesOS/qubes-gui-rust | `ShmCmd` is sent with the wrong message type and panics, the length check of `MSG_MFNDUMP` is wrong at both ends, and `MSG_RESIZE` counts as unknown | Send `ShmCmd` as `MSG_MFNDUMP`, check the length like `MSG_WINDOW_DUMP`, accept `MSG_RESIZE` with the size of a `WindowSize` |
| QubesOS/qubes-gui-rust | The `vchan` crate does not build without the `castable` feature | Fix the name in the `static_assert!` macro |
| QubesOS/qubes-gui-rust | `Vchan::send()` and `Vchan::recv()` fail for a buffer larger than the ring, and a buffer over `INT_MAX` bytes fails in `read()` and `write()` | Move the data with `libvchan_write()` and `libvchan_read()` in a loop of at most `INT_MAX` bytes |
| QubesOS/qubes-gui-rust | A peer can move the ring indexes after the reader checked them and make the blocking call wait for ever | Bind `libvchan_set_blocking()` and make the vchan of a connection non-blocking |
| QubesOS/qubes-gui-rust | The queue of unsent data has no limit, and a message whose second write failed leaves the stream going on | Fail when 4 MiB are queued and put the stream in the error state after a failed write |
| QubesOS/panic_report | A log of more than about 125 KiB from a QR code makes the page throw a stack overflow, UTF-8 comes out as garbage, and a link can inflate to more than 100 MB | Inflate in chunks, decode with `TextDecoder` and stop at 4 MiB with an error in the page |
| QubesOS/panic_report | Input that is not decimal digits, such as `0x10` or `-5`, is decoded as a number or leaves a blank page | Accept only digits and show an error |
| QubesOS/panic_report | The test for the last group of digits uses `chunk.len`, which does not exist | Use `chunk.length` |
| QubesOS/panic_report | The functions assign to variables that they do not declare | Declare them and use strict mode |
| QubesOS/panic_report | The GitLab Pages job fails because `docs` is a symlink | Copy with `cp -rL` |
| QubesOS/qubes-g2g-report | The HTML report prints job names, branches and links as they come from GitLab | Turn on autoescape for the HTML template |
| QubesOS/qubes-g2g-report | A job path such as `@example.org/x` makes a link to another host, and any URL is taken for `--gitlab` | Refuse a path without a leading slash and a URL that is not https |
| QubesOS/qubes-g2g-report | Both queries post to gitlab.com whatever `--gitlab` says, so a token for another instance goes to gitlab.com, and the query for a branch has no token, no timeout and no error check | Send both queries through one function that uses the given URL and token |
| QubesOS/qubes-g2g-report | A branch is put into the query text, and the alias for 4.3-fix is `43fix`, which is not a GraphQL name | Pass the branches, the project path and the cursor as variables, with fixed aliases |
| QubesOS/qubes-linux-gbulb | `series-debian.conf` lists two patches that are not in the repository | Remove them |
| QubesOS/qubes-linux-gbulb | `debian-quilt` skips a missing patch without a word, mangles backslashes and breaks on blank lines | Exit with an error that names the patch, read with `-r`, skip blank and comment lines |
| QubesOS/qubes-linux-gbulb | The `Source:` line of the spec has the path with the hash of one release | Use the URL of `.qubesbuilder` |

## Left out on purpose

- **QubesOS/qubes-gui-rust.** `Vchan::wait()` and `Vchan::fd()` still ignore the error return of libvchan. Changing them changes public signatures and the test mock, and a failed wait shows up as a closed connection. `Event::Unmap` is not produced, because only an agent sends `MSG_UNMAP`. If `reconnect()` fails, the stream has no vchan and later calls can panic, as the documentation of `Connection::reconnect()` already says. The change of the initial state of `RawMessageStream::daemon()` has no unit test, because that constructor needs a real vchan.
- **QubesOS/qubes-gui-rust, qubes-castable.** The 16 dead-code warnings of the nonzero macros in `qubes-castable` and the warning about `.cargo/config` are on the base too, and the patches do not touch them. `verify.sh` checks that no warning is added.
- **QubesOS/panic_report.** The repository has no tests, so the checks are only in `harnesses/`. The decoder for the legacy format is not changed.
- **QubesOS/qubes-g2g-report.** The request for the builder configuration still has no timeout.
- **QubesOS/qubes-linux-gbulb.** `.qubesbuilder` calls the `debian-quilt` of qubes-builderv2, which still skips a missing patch. Only the copy in this repository is fixed.

## Things to know before sending

- **Overlaps.** The only open pull request in the four repositories is QubesOS/qubes-gui-rust#2, which holds the whole tree as a place for review comments, so nothing conflicts with it. The other three repositories have none open.
- **Size.** The Rust patches are 13 commits and the other repositories 12 in all. Each commit is one change, and the test commits follow the fix that they test.
- **Behaviour changes.** `Vchan::set_blocking()` and `Event::DumpAck` are new. The payload of `Event::Resize` is now `WindowSize`. A connection never blocks any more, so a short ring is an error and the stream goes to the error state. `--gitlab` has to be an https URL. A job path that does not start with a slash stops the report.
- **Not tested on a live system.** The Rust checks use a stand-in for libvchan with the semantics of the real library, and the real library is not linked. Nothing ran in a Qubes OS installation, in a real browser, or against gitlab.com. The panic_report page runs in Node with a small stand-in for the DOM.
- **Trailers.** No commit has a `Signed-off-by` or `Co-authored-by` line.
- **Failing tests on the base.** The `before` runs of `verify.sh` fail on purpose. The tests of `qubes-gui-rust` for non-blocking calls do not even compile on the base, because `set_blocking()` is new.

## Review

A reviewer from another model family read every patch, test, harness, commit shape, the packaging files and this page. It raised six points about the code. I checked each against the code, and none held up.

- The length of a skipped message is reduced in place, so no data is lost.
- The decoder keeps partial UTF-8 sequences between chunks, and the harness puts a three byte character on a chunk border.
- The variable for the trailing byte count is defined at the top of its function.
- A GraphQL variable without a `!` may be left out.
- The queue cannot pass its limit, because one function adds to it.
- A name with stray white space now fails loudly in the script.

The reviewer ran `verify.sh` and compared the resulting trees with `trees.json`.

## How it was checked

`verify.sh` makes a shared clone per repository in a scratch directory, applies the patches, compares each resulting tree with `trees.json` and runs the checks. "Before" is the base commit, with the test commits for qubes-gui-rust. "After" has every patch. Each "before" run has to fail and each "after" run has to pass. Each commit is also built and checked on its own. `style-check.log` has the mechanical checks of the commit messages, the shapes and this page, with no failures.

```
REPOS_ROOT=/path/to/checkouts ./verify.sh
```

The header of the script lists the tools and the variables it reads.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs | Gemini 4 Neon |
| Patches, tests, harnesses, this page and all checks | Claude Sonnet 5.5 |
| Review of the patches, tests, harnesses, shapes and this page by another model family | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon found the bugs, Claude Sonnet 5.5 wrote and checked everything, Gemini 4 Carbon reviewed it, nothing by hand.

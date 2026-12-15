# qubes-builderv2: symlinks cannot leave their entry during copy-out (lead refuted)

The lead was a gap in pull request
[QubesOS/qubes-builderv2#274](https://github.com/QubesOS/qubes-builderv2/pull/274), which this audit project
opened earlier. The lead did not hold. The receiving side of copy-out refuses a symlink that points outside its own
top-level entry, so the rename that #274 adds cannot change where an accepted link points. That refusal is in
the code and the test table of the validator. A run on a Qubes host showed only the stock sender refusing such
links.

## The lead

With #274 the Qubes executor unpacks what a build disposable sends into an empty temporary directory and then
renames the requested entry into its destination, for example `artifacts/sources/`. The unpacker checks symlinks
while it writes into the temporary directory. The question was whether a symlink that is fine there could point
at a sibling, such as the sources of another component, once the entry sits in the destination.

## Why it does not work

The receiving side is `qfile-unpacker` from qubes-linux-utils. It validates every symlink before it creates the
link, and the test table of the validator states the rules. At `a760ba7cd959279a9644a47e62c958d10375d600`:

```text
278:        // Top level cannot be symlink
279-        TEST("a", "b", 0, false),
280-        TEST("a/b", "../a", 0, false),
281-        TEST("a", "b", 0, false),
282-        // Symbolic links cannot escape
283-        TEST("a/b", "../a", 0, false),
284-        TEST("a/b", "../a", 0, false),
285-        TEST("a/b", "../a/b/c", 0, false),
286-        TEST("a/b", "../a/b/c", 0, false),
287-        TEST("a/b/c", "../../a", 0, false),
288-        TEST("a/b/c", "../../a", 0, false),
289-        TEST("a/b", "a", 0, true),
290-        TEST("a/b/c", "../a", 0, true),
```

The last field says whether the link is allowed. A top-level entry cannot be a symlink, and a symlink below
`a/` cannot reach above `a/`. Every link that passes stays inside the one entry that the builder renames, so
the rename cannot make the link point at a sibling. The test builds and passes at that commit
(`validator-test.log`, exit status 0).

## The run on a Qubes host

`qfile-copy-bare-metal.log` is a run on a bare-metal Qubes OS 4.3 host with kernel samepage merging off. A
throwaway qube sent four test entries through `qfile-agent` to `qfile-unpacker`. The qube had `qubes-utils`
4.3.19 and `qubes-core-agent` 4.3.48. The test followed the sequence of #274: unpack into a staging directory,
rename the entry, read it through its final path. The log doesn't say whether the test used the code of #274 or
its own commands.

- `good/x`, a link to a file in the same directory: the sender accepted it (exit 0), and the file was readable
  after the rename.
- `evil1/x -> ../sibling/target`: the sender refused it (exit 1), and nothing was there after the rename.
- `evil-top -> sibling`, a link at the top level: refused in the same way.
- `evil2/x -> ../../sibling/target`: refused in the same way.

In the three refused cases the sender stopped with `Link has been severed`, the unpacker ended with status 67,
and no link was written. The qube was removed afterwards (`leftover_qubes=0`).

## What this does not cover

The sender in that run was the stock `qfile-agent`, which refuses such links itself. A hostile sender that
skips this check was not run. For that case the conclusion rests on the validator of the receiver and on its
test table above, not on the run.

The script that produced `qfile-copy-bare-metal.log` was not kept, so nobody can repeat that run from this
folder. The validator test can be repeated:

```sh
git clone https://github.com/QubesOS/qubes-linux-utils
git -C qubes-linux-utils checkout a760ba7cd959279a9644a47e62c958d10375d600
sh run-validator-test.sh qubes-linux-utils
```

The script needs `gcc`, `make` and the ICU development files. I ran it on 14 December 2026 on Ubuntu 24.04 with
gcc 13.3.0. Kernel samepage merging was on there, and the result does not depend on timing or memory.

## Files

- `qfile-copy-bare-metal.log`: the run on the Qubes host.
- `run-validator-test.sh`, `validator-test.log`: the test of the validator at the named commit.

Two names were replaced in the log of the run. The host name now reads `bare-metal host 2`, and the test qube
now reads `build-cage`. The log file was renamed. No other byte changed.

The proof for #274 itself is in
[`../QubesOS__qubes-builderv2__copy-out-isolation/`](../QubesOS__qubes-builderv2__copy-out-isolation/README.md).

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Gemini 4 Neon, run of the validator test and text by Claude Fable 5.2, corrections by Claude Opus 5.5, review of the text by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. Claude Fable 5.2 declined the verification step after reading the files.

Written with AI assistance.

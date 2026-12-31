#!/bin/bash
# Runs utils/multisigntx-combine and bitcoin() of utils/proof_of_freshness.py
# of qubes-secpack with stand-ins for the electrum, feedparser and network
# modules.
#
# multisigntx-combine reads files of raw transactions, one per line, with
# empty lines and comments between them, and writes one transaction with all
# the signatures. The stand-in Transaction accepts hex strings and joins them
# with +, so the output shows which lines were used. The script is run with
# --quiet, because its progress messages use the Python 2 print statement.
#
# bitcoin() asks blockchain.info for the blocks of a height. The answer has
# the orphaned blocks of that height too, with main_chain set to false.
#
# usage: utils.sh CHECKOUT [GROUP]
#   CHECKOUT is a checkout of qubes-secpack. It is only read.
#   GROUP is one of
#     combine    utils/multisigntx-combine
#     freshness  utils/proof_of_freshness.py
#     all        every group (default)
#
# Exit status: 0 if every case passes, 1 otherwise.

checkout="${1:?usage: $0 CHECKOUT [GROUP]}"
group="${2:-all}"
checkout="$(cd "$checkout" && pwd)"

group_combine() {
    PYTHONDONTWRITEBYTECODE=1 python3 - "$checkout/utils/multisigntx-combine" <<'EOF'
import contextlib
import importlib.machinery
import importlib.util
import io
import os
import re
import sys
import tempfile
import types


class Transaction:
    def __init__(self, raw):
        if not re.fullmatch(r"[0-9a-f]+", raw):
            raise ValueError("not a transaction: %r" % raw)
        self.parts = [raw]

    def update_signatures(self, raw):
        if not re.fullmatch(r"[0-9a-f]+", raw):
            raise ValueError("not a transaction: %r" % raw)
        self.parts.append(raw)

    @property
    def raw(self):
        return "+".join(self.parts)


electrum = types.ModuleType("electrum")
electrum.transaction = types.ModuleType("electrum.transaction")
electrum.transaction.Transaction = Transaction
sys.modules["electrum"] = electrum
sys.modules["electrum.transaction"] = electrum.transaction

loader = importlib.machinery.SourceFileLoader("multisigntx_combine", sys.argv[1])
module = importlib.util.module_from_spec(importlib.util.spec_from_loader("multisigntx_combine", loader))
loader.exec_module(module)

failures = 0


def check(name, want, got):
    global failures
    if got == want:
        print("PASS " + name)
    else:
        print('FAIL %s: got %r, want %r' % (name, got, want))
        failures += 1


def combine(content, same_file=False):
    """How the script ends and what the output file holds, for a file with CONTENT."""
    with tempfile.TemporaryDirectory() as directory:
        path_in = os.path.join(directory, "in")
        path_out = path_in if same_file else os.path.join(directory, "out")
        with open(path_in, "w") as f:
            f.write(content)
        sys.argv = ["multisigntx-combine", "--quiet", path_in, path_out]
        try:
            with contextlib.redirect_stderr(io.StringIO()):
                module.main()
            status = "ok"
        except SystemExit as e:
            status = "exit %s" % e.code
        except Exception as e:
            status = "error " + type(e).__name__
        if not os.path.exists(path_out):
            return status, "no file"
        with open(path_out) as f:
            return status, f.read()


check("two transactions are combined", ("ok", "aa+bb\n"), combine("aa\nbb\n"))
check("empty lines and comments between transactions are skipped", ("ok", "aa+bb+cc\n"),
      combine("aa\n\n# a comment\nbb\n  \ncc\n"))
check("a comment before the first transaction is skipped", ("ok", "aa+bb\n"),
      combine("# signed by A\naa\nbb\n"))
check("an empty line before the first transaction is skipped", ("ok", "aa+bb\n"),
      combine("\naa\nbb\n"))
check("a file as input and output: the combined transaction replaces it", ("ok", "aa+bb\n"),
      combine("aa\nbb\n", same_file=True))
check("an input of comments only is a usage error and creates no output", ("exit 2", "no file"),
      combine("# nothing signed yet\n\n"))
check("a file of comments only is kept when it is also the output", ("exit 2", "# nothing signed yet\n"),
      combine("# nothing signed yet\n", same_file=True))
check("a malformed second transaction: the output is not created", ("error ValueError", "no file"),
      combine("aa\nzz\n"))
check("a malformed second transaction: the file is kept when it is also the output",
      ("error ValueError", "aa\nzz\n"), combine("aa\nzz\n", same_file=True))

sys.argv = ["multisigntx-combine", "--quiet"]
stdin, stdout = io.StringIO("aa\nbb\n"), io.StringIO()
with contextlib.redirect_stdout(stdout):
    sys.stdin = stdin
    module.main()
check("standard input and output work", "aa+bb\n", stdout.getvalue())

sys.exit(1 if failures else 0)
EOF
}

group_freshness() {
    PYTHONDONTWRITEBYTECODE=1 python3 - "$checkout/utils/proof_of_freshness.py" <<'EOF'
import contextlib
import importlib.util
import io
import json
import sys
import types

sys.modules["feedparser"] = types.ModuleType("feedparser")
spec = importlib.util.spec_from_file_location("proof_of_freshness", sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)

failures = 0


def check(name, want, got):
    global failures
    if got == want:
        print("PASS " + name)
    else:
        print('FAIL %s: got "%s", want "%s"' % (name, got, want))
        failures += 1


class Response:
    def __init__(self, data):
        self.data = data

    def read(self):
        return self.data


def bitcoin(blocks):
    """What bitcoin() prints and the URLs it asks, for the answer BLOCKS."""
    urls = []

    def urlopen(url):
        urls.append(url)
        if url.endswith("getblockcount"):
            return Response(b"100")
        return Response(json.dumps({"blocks": blocks}).encode())

    module.urllib.request.urlopen = urlopen
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        module.bitcoin()
    return out.getvalue(), urls


main_block = {"hash": "main", "main_chain": True}
orphan = {"hash": "orphan", "main_chain": False}
for name, blocks, want in (
    ("a single block on the main chain", [main_block], "main"),
    ("the main chain block comes first", [main_block, orphan], "main"),
    ("an orphan comes first", [orphan, main_block], "main"),
):
    out, urls = bitcoin(blocks)
    check(name + ": the block printed", "Source: Blockchain.info\n%s\n" % want, out)
check("the blocks of the height 10 back are asked for",
      "https://blockchain.info/block-height/90?format=json", urls[-1])

sys.exit(1 if failures else 0)
EOF
}

status=0
case "$group" in
    combine | freshness) "group_$group" || status=1 ;;
    all) group_combine || status=1; group_freshness || status=1 ;;
    *) echo "unknown group: $group"; exit 2 ;;
esac
exit "$status"

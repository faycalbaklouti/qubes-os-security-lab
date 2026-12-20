#!/usr/bin/env python3
"""Search the Xen wave's function index by meaning, by similarity or by call.

usage:
  xenidx.py query --tree r44 "guest-controlled count used as an array index" -k 20
  xenidx.py similar r44:xen/common/grant_table.c:gnttab_copy_one -k 20
  xenidx.py callers r44:map_domain_pirq
  xenidx.py callees r44:xen/arch/x86/irq.c:map_domain_pirq
  xenidx.py sanity

A function is named tree:function, tree:path:function, or
tree:path:function:start when one file has two functions of that name
(#ifdef variants); an ambiguous name lists the candidates in that form.
`similar` ranks every function of the tree against the named one, so the
named function itself comes first. `callers` matches by name only.

Output is TSV with a header line. The index (records.tsv, calls.tsv,
vectors.npy, meta.json) lives in index/ next to this script, the embedding
model in model/; both stay local (no network, no external API). Long
functions are embedded as overlapping windows; a function's score is its best
window. Calls come from cscope and cover direct calls only: calls through
function pointers (hypercall tables, hvm_funcs, ops structures) are missing.
"""
import argparse
import csv
import json
import os
import sys
import time

import numpy as np

TREES = ("r43", "r44")
HOME = os.environ.get("XENIDX_HOME", os.path.dirname(os.path.abspath(__file__)))
INDEX = os.path.join(HOME, "index")
QUERY_TASK = "Given a description of code behaviour, retrieve the C functions of the Xen hypervisor that implement it"


class Encoder:
    def __init__(self, model_dir, kind, max_length=1024, threads=None):
        import torch
        from transformers import AutoModel, AutoTokenizer
        self.torch, self.kind, self.max_length = torch, kind, max_length
        torch.set_num_threads(threads or int(os.environ.get("XENIDX_THREADS", "4")))
        os.environ.setdefault("HF_HUB_OFFLINE", "1")
        side = "left" if kind == "qwen3" else "right"
        self.tok = AutoTokenizer.from_pretrained(model_dir, padding_side=side, local_files_only=True)
        self.model = AutoModel.from_pretrained(model_dir, trust_remote_code=(kind == "jina"), local_files_only=True,
                                               dtype=torch.bfloat16 if kind == "qwen3" else torch.float32)
        self.model.eval()

    def encode(self, texts, query=False, batch=16):
        torch = self.torch
        if query and self.kind == "qwen3":
            texts = [f"Instruct: {QUERY_TASK}\nQuery:{t}" for t in texts]
        out = []
        with torch.inference_mode():
            for i in range(0, len(texts), batch):
                enc = self.tok(texts[i:i + batch], padding=True, truncation=True, max_length=self.max_length,
                               return_tensors="pt")
                hidden = self.model(**enc).last_hidden_state
                mask = enc["attention_mask"]
                if self.kind == "qwen3":
                    vec = hidden[:, -1]
                else:
                    m = mask.unsqueeze(-1).to(hidden.dtype)
                    vec = (hidden * m).sum(1) / m.sum(1).clamp(min=1)
                vec = torch.nn.functional.normalize(vec.float(), p=2, dim=1)
                out.append(vec.numpy())
        return np.concatenate(out) if out else np.zeros((0, 1), dtype=np.float32)


class Index:
    def __init__(self, path=INDEX):
        self.meta = json.load(open(os.path.join(path, "meta.json")))
        with open(os.path.join(path, "records.tsv"), newline="") as f:
            self.records = list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))
        self.vectors = np.load(os.path.join(path, "vectors.npy"), mmap_mode="r")
        self.vec_of = np.array([int(r["vector"]) for r in self.records])
        with open(os.path.join(path, "calls.tsv"), newline="") as f:
            self.calls = list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))

    def encoder(self):
        return Encoder(os.path.join(HOME, self.meta["model_dir"]), self.meta["model_kind"],
                       self.meta.get("max_length", 1024))

    def rank(self, qvec, tree, k):
        rows = [i for i, r in enumerate(self.records) if r["tree"] == tree]
        sims = np.asarray(self.vectors[self.vec_of[rows]], dtype=np.float32) @ qvec.astype(np.float32)
        best = {}
        for i, s in zip(rows, sims):
            r = self.records[i]
            key = (r["path"], r["function"], r["start"])
            if key not in best or s > best[key][0]:
                best[key] = (float(s), i)
        top = sorted(best.values(), key=lambda x: -x[0])[:k]
        return [(s, self.records[i]) for s, i in top]

    def find(self, spec):
        tree, path, name, start = parse_spec(spec)
        hits = [r for r in self.records if r["tree"] == tree and r["function"] == name
                and (not path or r["path"] == path) and (start is None or r["start"] == start)]
        if not hits:
            raise SystemExit(f"no function {spec!r} in the index")
        places = sorted({(r["path"], int(r["start"])) for r in hits})
        if len(places) > 1:
            raise SystemExit(f"{spec!r} is ambiguous, write tree:path:function:start; candidates: "
                             + ", ".join(f"{tree}:{p}:{name}:{s}" for p, s in places))
        return hits


def parse_spec(spec):
    """(tree, path, function, start) of tree:[path:]function[:start]; path is '' and start None when absent."""
    tree, _, rest = spec.partition(":")
    if tree not in TREES:
        raise SystemExit(f"unknown tree {tree!r} in {spec!r}; the trees are {', '.join(TREES)}")
    head, _, last = rest.rpartition(":")
    start = None
    if head and last.isdigit():
        rest, start = head, last
    path, _, name = rest.rpartition(":")
    return tree, path, name, start


def print_hits(hits):
    print("rank\tscore\ttree\tpath\tfunction\tstart\tend")
    for n, (s, r) in enumerate(hits, 1):
        print(f"{n}\t{s:.4f}\t{r['tree']}\t{r['path']}\t{r['function']}\t{r['start']}\t{r['end']}")


def cmd_query(idx, args):
    q = idx.encoder().encode([args.text], query=True)[0]
    print_hits(idx.rank(q, args.tree, args.k))


def cmd_similar(idx, args):
    hits = idx.find(args.function)
    vec = np.asarray(idx.vectors[[int(r["vector"]) for r in hits]], dtype=np.float32).mean(0)
    vec /= np.linalg.norm(vec) or 1.0
    print_hits(idx.rank(vec, hits[0]["tree"], args.k))


def cmd_callers(idx, args):
    tree, _, name, _ = parse_spec(args.function)
    print("tree\tcaller path\tcaller\tcaller start\tcall line")
    for c in idx.calls:
        if c["tree"] == tree and c["callee"] == name:
            print(f"{tree}\t{c['path']}\t{c['function']}\t{c['start']}\t{c['line']}")


def cmd_callees(idx, args):
    hits = idx.find(args.function)
    r = hits[0]
    print("tree\tpath\tfunction\tcallee\tcall line")
    for c in idx.calls:
        if c["tree"] == r["tree"] and c["path"] == r["path"] and c["function"] == r["function"] \
                and c["start"] == r["start"]:
            print(f"{r['tree']}\t{r['path']}\t{r['function']}\t{c['callee']}\t{c['line']}")


SANITY_QUERIES = ["guest-controlled count used as an array index",
                  "reading the same guest memory twice",
                  "hypercall continuation with a guest-controlled counter"]


def cmd_sanity(idx, args):
    t0 = time.time()
    enc = idx.encoder()
    load = time.time() - t0
    print(f"# model {idx.meta['model']} revision {idx.meta['revision']} ({idx.meta['license']}); "
          f"{len(idx.records)} records, {idx.vectors.shape[0]} vectors; model load {load:.1f}s")
    rng = np.random.default_rng(args.seed)
    funcs = [r for r in idx.records if r["tree"] == "r44" and r["part"] == "1" and r["parts"] == "1"
             and int(r["end"]) - int(r["start"]) >= 5]
    sample = [funcs[i] for i in rng.choice(len(funcs), size=min(args.n, len(funcs)), replace=False)]
    texts = [open(os.path.join(HOME, "trees", "r44", r["path"]), errors="replace").read().splitlines()
             [int(r["start"]) - 1:int(r["end"])] for r in sample]
    qv = enc.encode(["\n".join(t) for t in texts], query=True)
    first = 0
    print("check\tfunction\ttop hit\tscore")
    for r, v in zip(sample, qv):
        s, top = idx.rank(v, "r44", 1)[0]
        ok = (top["path"], top["function"], top["start"]) == (r["path"], r["function"], r["start"])
        first += ok
        print(f"self\t{r['path']}:{r['function']}\t{'SAME' if ok else top['path'] + ':' + top['function']}\t{s:.4f}")
    print(f"# self-retrieval: {first}/{len(sample)} functions return themselves first")
    for text in SANITY_QUERIES:
        t1 = time.time()
        q = enc.encode([text], query=True)[0]
        hits = idx.rank(q, "r44", 10)
        print(f"# query {text!r}: {time.time() - t1:.2f}s after model load")
        print_hits(hits)


def main(argv=None):
    ap = argparse.ArgumentParser(description="Search the Xen wave function index.")
    sub = ap.add_subparsers(dest="cmd", required=True)
    q = sub.add_parser("query")
    q.add_argument("--tree", default="r44", choices=TREES)
    q.add_argument("text")
    q.add_argument("-k", type=int, default=20)
    s = sub.add_parser("similar")
    s.add_argument("function", help="tree:function, tree:path:function or tree:path:function:start")
    s.add_argument("-k", type=int, default=20)
    for name in ("callers", "callees"):
        c = sub.add_parser(name)
        c.add_argument("function", help="tree:function, tree:path:function or tree:path:function:start")
    sa = sub.add_parser("sanity")
    sa.add_argument("-n", type=int, default=50)
    sa.add_argument("--seed", type=int, default=19)
    args = ap.parse_args(argv)
    idx = Index(INDEX)
    {"query": cmd_query, "similar": cmd_similar, "callers": cmd_callers, "callees": cmd_callees,
     "sanity": cmd_sanity}[args.cmd](idx, args)


if __name__ == "__main__":
    main()

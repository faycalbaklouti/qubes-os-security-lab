#!/usr/bin/env python3
"""Build the function-level semantic index of both trees.

usage: index_build.py records LANE_DIR OUT_DIR [--sample N]
       index_build.py embed OUT_DIR MODEL_DIR KIND [--threads N]

records: one record per in-scope function (G, D0, BOOT files of r43 and r44;
functions longer than 120 lines become overlapping 100-line windows), the
unique texts to embed, and the direct calls cscope sees inside each function.
embed: encodes the unique texts with xenidx.Encoder and writes vectors.npy.
"""
import argparse
import collections
import csv
import hashlib
import json
import os
import re
import subprocess
import sys
import time

import numpy as np

WINDOW, OVERLAP, LONG = 100, 20, 120
IMAGE = "localhost/xenwave-build:f41"


def read_tsv(path):
    with open(path, newline="") as f:
        return list(csv.DictReader(f, delimiter="\t", quoting=csv.QUOTE_NONE))


def windows(start, end):
    if end - start + 1 <= LONG:
        return [(start, end)]
    out, s = [], start
    while s <= end:
        e = min(s + WINDOW - 1, end)
        out.append((s, e))
        if e == end:
            break
        s = e - OVERLAP + 1
    return out


def cscope_calls(lane, tree, files, funcs):
    work = os.path.abspath(f"{lane}/work/cscope-{tree}")
    os.makedirs(work, exist_ok=True)
    with open(f"{work}/files.txt", "w") as f:
        f.write("\n".join(sorted(files)) + "\n")
    names = sorted({fn["function"] for fn in funcs})
    tree_dir = os.path.abspath(f"{lane}/trees/{tree}")
    podman = ["podman", "run", "--rm", "--network=none", "-v", f"{tree_dir}:/t:ro", "-v", f"{work}:/w", IMAGE,
              "sh", "-c"]
    subprocess.run(podman + ["cd /t && cscope -b -k -i /w/files.txt -f /w/cscope.out"], check=True)
    answers, crashed, todo = [], [], list(names)
    while todo:
        with open(f"{work}/queries.txt", "w") as f:
            f.write("".join(f"2{n}\n" for n in todo))
        rc = subprocess.run(podman + ["cd /t && cscope -d -l -f /w/cscope.out < /w/queries.txt > /w/answers.txt"]
                            ).returncode
        parts = re.split(r"(?m)^>> ", open(f"{work}/answers.txt", errors="replace").read())[1:]
        if rc == 0:
            answers += parts[:len(todo)]
            break
        done = max(len(parts) - 1, 0)
        answers += parts[:done]
        if done:
            todo = todo[done:]
            continue
        answers.append("cscope crashed on this query\n")
        crashed.append(todo[0])
        todo = todo[1:]
    if crashed:
        print(f"{tree}: cscope crashed on {len(crashed)} queries, recorded without calls: {', '.join(crashed)}")
    by_name = collections.defaultdict(list)
    for fn in funcs:
        by_name[fn["function"]].append(fn)
    calls, answered = [], 0
    for name, answer in zip(names, answers):
        head, _, body = answer.partition("\n")
        m = re.match(r"cscope: (\d+) lines?", head)
        if not m:
            continue
        answered += 1
        for line in body.splitlines()[:int(m.group(1))]:
            parts = line.split(" ", 3)
            if len(parts) < 3 or not parts[2].isdigit():
                continue
            path, callee, ln = parts[0], parts[1], int(parts[2])
            for fn in by_name[name]:
                if fn["path"] == path and int(fn["start"]) <= ln <= int(fn["end"]):
                    calls.append((tree, path, name, fn["start"], callee, ln))
    if len(answers) < len(names):
        raise SystemExit(f"{tree}: cscope gave {len(answers)} answers for {len(names)} queries")
    return sorted(set(calls)), answered, len(names)


def records(lane, out, sample):
    os.makedirs(out, exist_ok=True)
    scope = [r for r in read_tsv(f"{lane}/scope.tsv") if r["class"] in ("G", "D0", "BOOT")]
    texts, text_ids, recs, all_calls = [], {}, [], []
    for tree in ("r44", "r43"):
        files = [r["path"] for r in scope if r["tree"] == tree]
        funcs = []
        for path in files:
            for fn in read_tsv(f"{lane}/functions/{tree}/{path}.tsv"):
                funcs.append(dict(fn, path=path))
        if sample and tree == "r44":
            rng = np.random.default_rng(7)
            keep = set(rng.choice(len(funcs), size=min(sample, len(funcs)), replace=False).tolist())
            funcs = [f for i, f in enumerate(funcs) if i in keep]
        elif sample:
            continue
        lines_of = {}
        for fn in funcs:
            path = fn["path"]
            if path not in lines_of:
                lines_of[path] = open(f"{lane}/trees/{tree}/{path}", errors="replace").read().splitlines()
            src = lines_of[path]
            start, end = int(fn["start"]), int(fn["end"])
            parts = windows(start, end)
            for n, (ws, we) in enumerate(parts, 1):
                body = "\n".join(src[ws - 1:we])
                text = f"// {path}: {fn['function']}" + (f" (part {n}/{len(parts)})" if len(parts) > 1 else "") \
                       + "\n" + body
                h = hashlib.sha256(text.encode()).hexdigest()
                if h not in text_ids:
                    text_ids[h] = len(texts)
                    texts.append(text)
                recs.append((tree, path, fn["function"], start, end, fn["kind"], n, len(parts), ws, we,
                             text_ids[h]))
        calls, blocks, names = cscope_calls(lane, tree, [f for f in files if not f.endswith(".S")], funcs)
        print(f"{tree}: {len(funcs)} functions, cscope answered {blocks}/{names} names, {len(calls)} calls")
        all_calls += calls
    with open(f"{out}/records.tsv", "w") as f:
        f.write("tree\tpath\tfunction\tstart\tend\tkind\tpart\tparts\twstart\twend\tvector\n")
        for r in recs:
            f.write("\t".join(map(str, r)) + "\n")
    with open(f"{out}/calls.tsv", "w") as f:
        f.write("tree\tpath\tfunction\tstart\tcallee\tline\n")
        for c in all_calls:
            f.write("\t".join(map(str, c)) + "\n")
    with open(f"{out}/texts.jsonl", "w") as f:
        for t in texts:
            f.write(json.dumps(t) + "\n")
    print(f"records={len(recs)} unique_texts={len(texts)} calls={len(all_calls)}")


def embed(out, model_dir, kind, threads, reuse=None):
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "xenwave"))
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import xenidx
    texts = [json.loads(l) for l in open(f"{out}/texts.jsonl")]
    vecs, known = None, {}
    if reuse:
        old_vecs = np.load(f"{reuse}/vectors.npy")
        known = {json.loads(l): i for i, l in enumerate(open(f"{reuse}/texts.jsonl"))}
        vecs = np.zeros((len(texts), old_vecs.shape[1]), dtype=np.float16)
        for i, t in enumerate(texts):
            if t in known:
                vecs[i] = old_vecs[known[t]]
        print(f"REUSED {sum(t in known for t in texts)}/{len(texts)} vectors from {reuse}", flush=True)
    enc = xenidx.Encoder(model_dir, kind, max_length=1024, threads=threads)
    order = sorted((i for i in range(len(texts)) if texts[i] not in known), key=lambda i: len(texts[i]))
    t0 = time.time()
    step = 256
    for i in range(0, len(order), step):
        idx = order[i:i + step]
        v = enc.encode([texts[j] for j in idx], query=False, batch=16)
        if vecs is None:
            vecs = np.zeros((len(texts), v.shape[1]), dtype=np.float16)
        vecs[idx] = v.astype(np.float16)
        done = min(i + step, len(order))
        print(f"EMBED {done}/{len(order)} {time.time() - t0:.0f}s", flush=True)
    np.save(f"{out}/vectors.npy", vecs)
    print(f"EMBED_DONE {len(texts)} texts in {time.time() - t0:.0f}s dim={vecs.shape[1]}")


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    r = sub.add_parser("records")
    r.add_argument("lane")
    r.add_argument("out")
    r.add_argument("--sample", type=int, default=0)
    e = sub.add_parser("embed")
    e.add_argument("out")
    e.add_argument("model_dir")
    e.add_argument("kind", choices=["jina", "qwen3"])
    e.add_argument("--threads", type=int, default=16)
    e.add_argument("--reuse", help="index dir whose vectors are reused for identical texts")
    args = ap.parse_args()
    if args.cmd == "records":
        records(args.lane, args.out, args.sample)
    else:
        embed(args.out, args.model_dir, args.kind, args.threads, args.reuse)


if __name__ == "__main__":
    main()

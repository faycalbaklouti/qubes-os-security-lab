
import json, sys, time
sys.path.insert(0, "<lanes>/qubeswave")
import qubesidx

with open("<lanes>/QUBES-VARIANT-SWEEP-2/work/queries.json") as f:
    queries = json.load(f)

t0 = time.time()
idx = qubesidx.Index()
enc = idx.encoder(threads=8)
print(f"Loaded model in {time.time()-t0:.2f}s", flush=True)

texts = [q["query"] for q in queries]
qvecs = enc.encode(texts, query=True, batch=16)

out = []
for q, qv in zip(queries, qvecs):
    hits_r44 = idx.rank(qv, "r44", 20)
    hits_r43 = idx.rank(qv, "r43", 10)
    out.append({
        "num": q["num"],
        "batch": q["batch"],
        "cls": q["cls"],
        "parent": q["parent"],
        "query": q["query"],
        "r44_hits": [
            {"score": round(s, 4), "repo": r["path"].split("/")[0], "path": r["path"], "function": r["function"], "start": r["start"], "end": r["end"]}
            for s, r in hits_r44
        ],
        "r43_hits": [
            {"score": round(s, 4), "repo": r["path"].split("/")[0], "path": r["path"], "function": r["function"], "start": r["start"], "end": r["end"]}
            for s, r in hits_r43
        ],
    })

with open("<lanes>/QUBES-VARIANT-SWEEP-2/work/semantic_results.json", "w") as f:
    json.dump(out, f, indent=2)
print(f"Done in {time.time()-t0:.2f}s, wrote {len(out)} query results", flush=True)

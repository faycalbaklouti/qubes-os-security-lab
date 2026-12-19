set -e
cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219
test -f work/idx-full2/vectors.npy
python3 - <<'PY'
import json, csv
ids = json.load(open("work/models/models.json"))
recs = sum(1 for _ in open("work/idx-full2/records.tsv")) - 1
calls = sum(1 for _ in open("work/idx-full2/calls.tsv")) - 1
texts = sum(1 for _ in open("work/idx-full2/texts.jsonl"))
meta = {"model": "Qwen/Qwen3-Embedding-0.6B", "revision": ids["Qwen/Qwen3-Embedding-0.6B"]["sha"],
        "license": "apache-2.0", "model_dir": "model", "model_kind": "qwen3", "max_length": 1024,
        "query_instruction": "Given a description of code behaviour, retrieve the C functions of the Xen hypervisor that implement it",
        "records": recs, "vectors": texts, "calls": calls, "window_lines": 100, "window_overlap": 20,
        "long_function_lines": 120, "trees": ["r44", "r43"], "vector_dtype": "float16", "model_dtype": "bfloat16",
        "compared_with": {"model": "jinaai/jina-embeddings-v2-base-code",
                          "revision": ids["jinaai/jina-embeddings-v2-base-code"]["sha"], "license": "apache-2.0"}}
json.dump(meta, open("work/idx-full2/meta.json", "w"), indent=1)
print(json.dumps(meta))
PY
mkdir -p index
cp work/idx-full2/records.tsv work/idx-full2/calls.tsv work/idx-full2/vectors.npy work/idx-full2/meta.json index/
{ echo "# Embedding model comparison on a 1,500-function sample of r44 (xenidx.py sanity -n 50 on the lab host)"; for m in qwen3 jina; do echo; echo "## $m"; cat logs/sanity-sample-$m.txt; done; } > index/model-comparison.txt
ln -sfn work/models/Qwen3-Embedding-0.6B model
ls -la index model
echo FINALIZE_DONE

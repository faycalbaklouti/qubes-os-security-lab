set -e
cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 16 | tail -n 1
J=models/jina-embeddings-v2-base-code
cp -n models/jina-bert-v2-qk-post-norm/configuration_bert.py models/jina-bert-v2-qk-post-norm/modeling_bert.py $J/
python3 - <<'PY'
import json
p = "models/jina-embeddings-v2-base-code/config.json"
c = json.load(open(p))
c["auto_map"] = {k: v.split("--", 1)[1] for k, v in c["auto_map"].items()}
json.dump(c, open(p, "w"), indent=2)
print("auto_map", c["auto_map"])
PY
rm -rf idx-sample && venv-emb/bin/python /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/scripts/index_build.py records /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219 idx-sample --sample 1500
for m in qwen3 jina; do rm -rf idx-$m; mkdir -p idx-$m; cp idx-sample/records.tsv idx-sample/calls.tsv idx-sample/texts.jsonl idx-$m/; done
( venv-emb/bin/python /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/scripts/index_build.py embed idx-qwen3 models/Qwen3-Embedding-0.6B qwen3 --threads 14 > /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/embed-sample-qwen3.log 2>&1; echo "QWEN_RC $?"; tail -n 1 /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/embed-sample-qwen3.log ) &
( venv-emb/bin/python /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/scripts/index_build.py embed idx-jina $J jina --threads 14 > /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/embed-sample-jina.log 2>&1; echo "JINA_RC $?"; tail -n 1 /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/embed-sample-jina.log ) &
wait
echo CMP_EMBED_DONE

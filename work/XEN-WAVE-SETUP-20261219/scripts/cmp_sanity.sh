cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work
while [ ! -f idx-qwen3/vectors.npy ] || [ ! -f idx-jina/vectors.npy ]; do sleep 10; done
for m in qwen3 jina; do
  case $m in qwen3) MD=models/Qwen3-Embedding-0.6B; NAME=Qwen/Qwen3-Embedding-0.6B;; jina) MD=models/jina-embeddings-v2-base-code; NAME=jinaai/jina-embeddings-v2-base-code;; esac
  H=home-$m; rm -rf $H; mkdir -p $H; ln -s ../idx-$m $H/index; ln -s ../$MD $H/model; ln -s /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/trees $H/trees
  REV=$(python3 -c "import json;print(json.load(open('models/models.json'))['$NAME']['sha'])")
  python3 -c "import json;json.dump({'model':'$NAME','revision':'$REV','license':'apache-2.0','model_dir':'model','model_kind':'$m','max_length':1024},open('idx-$m/meta.json','w'),indent=1)"
  ( XENIDX_HOME=/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/$H /usr/bin/time -f "$m sanity %es" venv-emb/bin/python /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/scripts/xenidx.py sanity -n 50 > /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/sanity-sample-$m.txt 2>&1; echo "SANITY_$m rc=$?" ) &
done
wait
grep -h '^# ' /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/sanity-sample-qwen3.txt /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/sanity-sample-jina.txt
tail -n 1 /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/sanity-sample-qwen3.txt /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/logs/sanity-sample-jina.txt
echo CMP_SANITY_DONE

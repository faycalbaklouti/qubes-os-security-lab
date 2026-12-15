set -u
V=<venv>/bin
for spec in "main:<main checkout>" "branch:<branch checkout>"; do
  name=${spec%%:*}; dir=${spec#*:}
  out=lint/lint3-$name.txt
  {
    cd "$dir"
    echo "== $(git log -1 --format='commit %H') tree $(git rev-parse HEAD^{tree})"
    echo "\$ yamllint ."
    PATH=$V:$PATH yamllint . ; echo "rc=$?"
    echo "\$ ansible-lint"
    PATH=$V:$PATH ansible-lint 2>&1 ; echo "rc=$?"
    echo "\$ $(cat scripts/shellcheck-cmd.sh)"
    PATH=$V:$PATH bash scripts/shellcheck-cmd.sh ; echo "rc=$?"
    echo "files the selection matched: $(git ls-files -z | xargs -0 file --mime-type | awk -F': *' '$2 == "text/x-shellscript" && $1 !~ /\.(j2|tpl|jinja2?)$/ {print $1}' | wc -l)"
  } > "$out" 2>&1
done

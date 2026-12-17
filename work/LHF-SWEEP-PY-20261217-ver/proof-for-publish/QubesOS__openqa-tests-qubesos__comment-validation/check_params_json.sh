#!/bin/bash
# Runs the real scripts/start-openqa-repo with curl and jq replaced by local
# stubs (nothing leaves the machine) and checks whether params.txt is valid
# JSON when a pipeline variable contains a double quote.
set -u
SCRIPT=$1
work=$(mktemp -d)
mkdir "$work/bin"
cat > "$work/bin/curl" <<'EOF'
#!/bin/sh
echo "curl $*" >> "$STUB_LOG"
echo '[]'
EOF
cat > "$work/bin/jq" <<'EOF'
#!/bin/sh
cat > /dev/null
echo 'https://gitlab.invalid/QubesOS/qubes-continuous-integration/-/jobs/1'
EOF
chmod +x "$work/bin/curl" "$work/bin/jq"

run() {
  label=$1; shift
  d=$(mktemp -d -p "$work")
  echo 'https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaa' > "$d/pull-requests.txt"
  (cd "$d" && env -i PATH="$work/bin:/usr/bin:/bin" STUB_LOG="$d/stub.log" \
      CI_API_V4_URL=https://gitlab.invalid/api/v4 CI_PROJECT_ID=1 \
      CI_PIPELINE_ID=1 CI_JOB_TOKEN=lab "$@" sh "$SCRIPT" > /dev/null 2> "$d/trace.txt")
  echo "== $label: $*"
  echo "params.txt:"
  cat "$d/params.txt"
  python3 -c 'import json, sys; d = json.load(open(sys.argv[1])); print("json.load: valid, keys", sorted(d))' "$d/params.txt" 2>&1 | tail -n 1
  echo "curl calls (stubbed):"
  sed 's/JOB-TOKEN: [^ ]*/JOB-TOKEN: <lab>/' "$d/stub.log"
}

echo "script: $SCRIPT"
run control TEST_TEMPLATES=fedora-42
run quote 'TEST_TEMPLATES=fedora-42"x'
rm -rf "$work"

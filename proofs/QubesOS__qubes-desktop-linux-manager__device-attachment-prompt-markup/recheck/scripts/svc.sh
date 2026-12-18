#!/bin/sh
set -e
for s in e2e.VerDef e2e.VerB e2e.VerNoDef; do
  cat > "/etc/qubes-rpc/$s" <<'EOF'
#!/bin/sh
echo "ALLOWED-$(hostname)"
EOF
  chmod 0755 "/etc/qubes-rpc/$s"
done

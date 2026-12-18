# Runs in the vault as root. Lab instrument, not part of the package: the agent service gets an askpass program
# that logs every prompt and answers yes, so a confirmation request becomes visible instead of a refusal.
cat > /usr/local/bin/rvss-askpass <<'EOF'
#!/bin/sh
echo "$(date -u +%T) prompt=$SSH_ASKPASS_PROMPT: $1" >> /home/user/askpass.log
exit 0
EOF
chmod 755 /usr/local/bin/rvss-askpass
mkdir -p /etc/systemd/system/split-ssh-agent@work.service.d
printf '[Service]\nEnvironment=SSH_ASKPASS=/usr/local/bin/rvss-askpass SSH_ASKPASS_REQUIRE=force\n' > /etc/systemd/system/split-ssh-agent@work.service.d/rvss-askpass.conf
cat /etc/systemd/system/split-ssh-agent@work.service.d/rvss-askpass.conf
systemctl daemon-reload
systemctl restart split-ssh-agent@work.service
sleep 3
for P in $(pgrep -x ssh-agent); do
  grep -q 'split-ssh-agent@work' /proc/$P/cgroup 2>/dev/null || continue
  echo "service ssh-agent pid $P ($(ps -o label= -p $P)) env: $(tr '\0' '\n' < /proc/$P/environ | grep -E '^SSH_ASKPASS' | tr '\n' ' ')"
done

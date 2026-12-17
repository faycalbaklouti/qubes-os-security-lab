cat > /etc/yum.repos.d/tpl.repo <<'EOF'
[tpl-itl]
name=tpl-itl
baseurl=https://yum.qubes-os.org/r4.3/templates-itl/
gpgcheck=0
[tpl-community]
name=tpl-community
baseurl=https://yum.qubes-os.org/r4.3/templates-community/
gpgcheck=0
EOF
dnf5 -q repoquery --releasever=41 --repo=tpl-itl --qf '%{name}-%{evr} %{downloadsize} %{location}\n' '*' 2>/dev/null | sort

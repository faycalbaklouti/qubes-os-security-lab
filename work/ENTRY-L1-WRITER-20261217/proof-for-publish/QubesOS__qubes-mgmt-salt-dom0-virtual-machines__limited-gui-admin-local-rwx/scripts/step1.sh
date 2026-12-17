sudo tee /srv/salt/e2e_l1w_gui.sls > /dev/null <<'EOF'
{% from "qvm/template-gui.jinja" import gui_common -%}
{{ gui_common('e2e-l1w-gui') }}
EOF
sudo qubesctl --dom0-only state.sls e2e_l1w_gui

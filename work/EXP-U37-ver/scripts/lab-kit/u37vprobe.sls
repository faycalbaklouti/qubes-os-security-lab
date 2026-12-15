{% import_json "securedrop_salt/config.json" as d %}

/home/user/u37v-probe.txt:
  file.managed:
    - contents: "rendered for {{ grains['id'] }}: hidserv.hostname={{ d.hidserv.hostname }} hidserv.key length={{ d.hidserv.key | length }} prefix={{ d.hidserv.key[:12] }}"

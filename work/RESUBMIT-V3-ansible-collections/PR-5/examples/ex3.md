Host name loaded from yaml inventory is of
ansible.parsing.yaml.objects.AnsibleUnicode type, which yaml module
doesn't know how to serialize. Convert it to str.

Fixes QubesOS/qubes-issues#10305

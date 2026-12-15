import yaml
p = '/etc/onion-grater.d/40_bisq.yml'
d = yaml.safe_load(open(p))
d[0]['commands']['SIGNAL'] = ['NEWNYM']
yaml.safe_dump(d, open(p, 'w'))

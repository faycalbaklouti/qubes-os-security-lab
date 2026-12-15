import inspect, re
import qubesmanager.firewall as m, qubesmanager.settings as s
print('qubesmanager.firewall from', m.__file__)
M = m.QubesFirewallRulesModel
for name in ('apply_rules', 'get_firewall_conf', 'append_child', 'set_vm', '__init__'):
    f = getattr(M, name)
    print('----', name, inspect.signature(f)); print(inspect.getsource(f)[:1500])
src = inspect.getsource(s)
for pat in (r'fw_model\.apply_rules', r'run_rule_dialog', r'FirewallModifiedOutsideError'):
    for mm in re.finditer(pat, src):
        a = src.rfind('\n', 0, mm.start() - 200); b = src.find('\n', mm.end() + 300)
        print('---- settings.py near', pat); print(src[a:b]); break
print('---- run_rule_dialog in firewall.py'); print(inspect.getsource(m.QubesFirewallRulesModel.run_rule_dialog)[:2600] if hasattr(M, 'run_rule_dialog') else 'n/a')

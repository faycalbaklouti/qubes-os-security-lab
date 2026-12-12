import json
import sys

sys.path.insert(0, '/home/user/perf2/bm')
import cloud

C = '/home/user/ovh3'
STATE = '/home/user/perf2/bm/order-state.json'
PLAN = '24rise01-v2'
DC = sys.argv[2] if len(sys.argv) > 2 else 'rbx'
step = sys.argv[1]


def api(method, path, body=None):
    st, data = cloud.ovh(method, path, body, cred=C)
    if st >= 300:
        raise SystemExit(f'{method} {path} -> HTTP {st}: {data}')
    return data


def save(state):
    with open(STATE, 'w') as f:
        json.dump(state, f, indent=1)


if step == 'prepare':
    cart = api('POST', '/order/cart', {'ovhSubsidiary': 'FR', 'description': 'perf2 bare-metal Qubes test host'})
    cart_id = cart['cartId']
    api('POST', f'/order/cart/{cart_id}/assign')
    item = api('POST', f'/order/cart/{cart_id}/eco', {'planCode': PLAN, 'pricingMode': 'default', 'duration': 'P1M', 'quantity': 1})
    item_id = item['itemId']
    opts = api('GET', f'/order/cart/{cart_id}/eco/options?planCode={PLAN}')
    by_family = {}
    for o in opts:
        if o.get('mandatory'):
            by_family.setdefault(o.get('family'), []).append(o['planCode'])
    print('mandatory option choices:', by_family)
    prefer = {'storage': f'softraid-2x512nvme-{PLAN}', 'memory': f'ram-32g-ecc-3200-{PLAN}'}
    chosen = {}
    for fam, codes in by_family.items():
        want = [c for c in codes if c == prefer[fam]] if fam in prefer else codes
        if not want:
            raise SystemExit(f'no {fam} option matching {prefer.get(fam)}: {codes}')
        chosen[fam] = (sorted(want)[0], 0)
    print('chosen options:', chosen)
    for fam, (code, _) in chosen.items():
        api('POST', f'/order/cart/{cart_id}/eco/options', {'itemId': item_id, 'planCode': code, 'pricingMode': 'default', 'duration': 'P1M', 'quantity': 1})
    req = api('GET', f'/order/cart/{cart_id}/item/{item_id}/requiredConfiguration')
    print('required configuration:', [(r.get('label'), r.get('allowedValues')) for r in req])
    values = {'dedicated_datacenter': DC, 'dedicated_os': 'none_64.en', 'region': 'europe'}
    for r in req:
        label = r.get('label')
        if label in values:
            api('POST', f'/order/cart/{cart_id}/item/{item_id}/configuration', {'label': label, 'value': values[label]})
    preview = api('GET', f'/order/cart/{cart_id}/checkout')
    prices = preview.get('prices', {})
    print('preview:', {k: (v.get('text') if isinstance(v, dict) else v) for k, v in prices.items()})
    print('details:', [(d.get('description'), d.get('totalPrice', {}).get('text')) for d in preview.get('details', [])])
    save({'cart': cart_id, 'item': item_id, 'plan': PLAN, 'dc': DC, 'options': chosen, 'preview_total': prices.get('withTax', {}).get('value')})
elif step == 'drop':
    print(api('DELETE', f'/order/cart/{sys.argv[2]}'))
elif step == 'checkout':
    s = json.load(open(STATE))
    order = api('POST', f"/order/cart/{s['cart']}/checkout", {'autoPayWithPreferredPaymentMethod': True, 'waiveRetractationPeriod': True})
    s['order'] = order.get('orderId')
    s['order_total'] = order.get('prices', {}).get('withTax', {}).get('value')
    save(s)
    print('order', s['order'], 'total with tax', s['order_total'], 'url-present', bool(order.get('url')))
else:
    raise SystemExit('usage: ovh_order.py prepare|checkout [dc]')

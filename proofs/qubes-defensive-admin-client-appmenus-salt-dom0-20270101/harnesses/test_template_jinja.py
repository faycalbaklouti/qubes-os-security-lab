"""Checks for the shared qube state template (qvm/template.jinja).

TREE: checkout of qubes-mgmt-salt-dom0-virtual-machines to test
"""
import os
import unittest

import jinja2
import yaml


def render_options(vm):
    env = jinja2.Environment(
        loader=jinja2.FileSystemLoader(os.environ['TREE']),
        extensions=['jinja2.ext.do'])
    env.filters['yaml'] = lambda value, flow=False: yaml.safe_dump(
        value, default_flow_style=flow)
    template = env.from_string(
        '{% from "qvm/template.jinja" import get_state_options %}'
        '{{ get_state_options(vm) }}')
    return yaml.safe_load(template.render(vm=vm))['qvm.vm']


class TemplateJinjaTest(unittest.TestCase):
    def test_devices_and_firewall_are_kept(self):
        options = render_options({
            'name': 'work',
            'prefs': [{'netvm': 'sys-firewall'}],
            'devices': [{'attach': [{'usb:sys-usb:1-1': []}]}],
            'firewall': [{'policy': 'drop'}],
        })
        actions = next(o['actions'] for o in options if 'actions' in o)
        self.assertEqual(actions, ['prefs', 'devices', 'firewall'])
        kept = {k for o in options for k in o}
        self.assertTrue({'devices', 'firewall'} <= kept)


if __name__ == '__main__':
    unittest.main()

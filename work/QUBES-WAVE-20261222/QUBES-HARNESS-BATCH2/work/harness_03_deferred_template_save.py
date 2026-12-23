#!/usr/bin/env python3
import os
import shutil
import sys
import tempfile
import xml.etree.ElementTree as ET

sys.path.insert(0, "<lanes>/QUBES-HARNESS-BATCH2/work")
import r44_env

r44_env.setup_r44_paths()

import qubes
import qubes.storage.callback


def get_vm_volume_config(xml_path, vm_name):
    tree = ET.parse(xml_path)
    for dom in tree.findall("./domains/domain"):
        name_el = dom.find("./properties/property[@name='name']")
        if name_el is not None and name_el.text == vm_name:
            vc = dom.find("./volume-config")
            return ET.tostring(vc, encoding="unicode") if vc is not None else "<MISSING>"
    return "<VM-NOT-FOUND>"


def main():
    print("=== Q44-G-0131-04: apply_deferred_template() calls vm.app.save() mid-Qubes.load() ===")
    tmpdir = tempfile.mkdtemp(prefix="q44_0131_04_", dir="<lanes>/QUBES-HARNESS-BATCH2/work")
    try:
        xml_path = os.path.join(tmpdir, "qubes.xml")
        pool_dir = os.path.join(tmpdir, "pool")
        os.makedirs(pool_dir, exist_ok=True)

        initial_xml = f"""<?xml version='1.0' encoding='utf-8'?>
<qubes version="3">
  <properties>
    <property name="default_pool">varlibqubes</property>
    <property name="default_kernel"></property>
  </properties>
  <labels>
    <label id="label-1" color="0xcc0000">red</label>
  </labels>
  <pools>
    <pool name="varlibqubes" driver="file" dir_path="{pool_dir}"/>
    <pool name="linux-kernel" driver="linux-kernel" dir_path="{pool_dir}"/>
  </pools>
  <domains>
    <domain id="domain-0" class="AdminVM">
      <properties/>
      <tags/>
      <features/>
      <devices class="block"/>
      <devices class="pci"/>
      <devices class="usb"/>
      <devices class="mic"/>
    </domain>
    <domain id="domain-1" class="TemplateVM">
      <properties>
        <property name="name">a-tpl1</property>
        <property name="qid">1</property>
        <property name="uuid">00000000-0000-4000-8000-000000000001</property>
        <property name="label">red</property>
      </properties>
      <tags/>
      <features/>
      <devices class="block"/>
      <devices class="pci"/>
      <devices class="usb"/>
      <devices class="mic"/>
      <volume-config>
        <volume name="root" pool="varlibqubes" vid="vm-templates/a-tpl1/root" rw="True" save_on_stop="True" snap_on_start="False" size="10737418240" revisions_to_keep="1"/>
        <volume name="private" pool="varlibqubes" vid="vm-templates/a-tpl1/private" rw="True" save_on_stop="True" snap_on_start="False" size="2147483648" revisions_to_keep="1"/>
        <volume name="volatile" pool="varlibqubes" vid="vm-templates/a-tpl1/volatile" rw="True" save_on_stop="False" snap_on_start="False" size="10737418240"/>
        <volume name="kernel" pool="linux-kernel" vid="" rw="False"/>
      </volume-config>
    </domain>
    <domain id="domain-2" class="TemplateVM">
      <properties>
        <property name="name">a-tpl2</property>
        <property name="qid">2</property>
        <property name="uuid">00000000-0000-4000-8000-000000000002</property>
        <property name="label">red</property>
      </properties>
      <tags/>
      <features/>
      <devices class="block"/>
      <devices class="pci"/>
      <devices class="usb"/>
      <devices class="mic"/>
      <volume-config>
        <volume name="root" pool="varlibqubes" vid="vm-templates/a-tpl2/root" rw="True" save_on_stop="True" snap_on_start="False" size="10737418240" revisions_to_keep="1"/>
        <volume name="private" pool="varlibqubes" vid="vm-templates/a-tpl2/private" rw="True" save_on_stop="True" snap_on_start="False" size="2147483648" revisions_to_keep="1"/>
        <volume name="volatile" pool="varlibqubes" vid="vm-templates/a-tpl2/volatile" rw="True" save_on_stop="False" snap_on_start="False" size="10737418240"/>
        <volume name="kernel" pool="linux-kernel" vid="" rw="False"/>
      </volume-config>
    </domain>
    <domain id="domain-3" class="AppVM">
      <properties>
        <property name="name">b-appvm</property>
        <property name="qid">3</property>
        <property name="uuid">00000000-0000-4000-8000-000000000003</property>
        <property name="label">red</property>
        <property name="template">a-tpl2</property>
        <property name="active_template">a-tpl1</property>
      </properties>
      <tags/>
      <features/>
      <devices class="block"/>
      <devices class="pci"/>
      <devices class="usb"/>
      <devices class="mic"/>
      <volume-config>
        <volume name="root" pool="varlibqubes" vid="appvms/b-appvm/root" rw="True" save_on_stop="False" snap_on_start="True" source="vm-templates/a-tpl1/root" size="10737418240"/>
        <volume name="private" pool="varlibqubes" vid="appvms/b-appvm/private" rw="True" save_on_stop="True" snap_on_start="False" size="2147483648" revisions_to_keep="1"/>
        <volume name="volatile" pool="varlibqubes" vid="appvms/b-appvm/volatile" rw="True" save_on_stop="False" snap_on_start="False" size="10737418240"/>
        <volume name="kernel" pool="linux-kernel" vid="" rw="False"/>
      </volume-config>
    </domain>
    <domain id="domain-4" class="AppVM">
      <properties>
        <property name="name">z-appvm</property>
        <property name="qid">4</property>
        <property name="uuid">00000000-0000-4000-8000-000000000004</property>
        <property name="label">red</property>
        <property name="template">a-tpl1</property>
      </properties>
      <tags/>
      <features/>
      <devices class="block"/>
      <devices class="pci"/>
      <devices class="usb"/>
      <devices class="mic"/>
      <volume-config>
        <volume name="root" pool="varlibqubes" vid="appvms/z-appvm/root" rw="True" save_on_stop="False" snap_on_start="True" source="vm-templates/a-tpl1/root" size="10737418240"/>
        <volume name="private" pool="varlibqubes" vid="appvms/z-appvm/private" rw="True" save_on_stop="True" snap_on_start="False" size="4294967296" revisions_to_keep="0"/>
        <volume name="volatile" pool="varlibqubes" vid="appvms/z-appvm/volatile" rw="True" save_on_stop="False" snap_on_start="False" ephemeral="True" size="10737418240"/>
        <volume name="kernel" pool="linux-kernel" vid="" rw="False"/>
      </volume-config>
    </domain>
  </domains>
</qubes>
"""
        with open(xml_path, "w") as f:
            f.write(initial_xml)

        before_z = get_vm_volume_config(xml_path, "z-appvm")
        print("[BEFORE Qubes.load()] z-appvm <volume-config>:")
        print(before_z.strip())

        qubes.Qubes(xml_path, offline_mode=True)

        after_z = get_vm_volume_config(xml_path, "z-appvm")
        print("\n[AFTER Qubes.load()] z-appvm <volume-config> on disk:")
        print(after_z.strip())

        wiped = (
            ("ephemeral" not in after_z)
            and ("revisions_to_keep" not in after_z)
            and ("<volume " not in after_z)
        )
        print(f"\n[CHECK] z-appvm volume-config wiped on disk = {wiped}")

        app2 = qubes.Qubes(xml_path, offline_mode=True)
        z2 = app2.domains["z-appvm"]
        print(
            f"[RELOAD-AFTER-WIPE] z-appvm volatile.ephemeral={z2.volumes['volatile'].ephemeral!r}, "
            f"private.size={z2.volumes['private'].size!r}, "
            f"private.revisions_to_keep={z2.volumes['private'].revisions_to_keep!r}"
        )

        cb_pool = object.__new__(qubes.storage.callback.CallbackPool)
        real_vol = z2.volumes["root"]
        cb_pool._cb_impl = type(
            "Impl", (), {"get_volume": lambda self, vid: real_vol}
        )()
        v1 = cb_pool.get_volume(real_vol.vid)
        v2 = cb_pool.get_volume(real_vol.vid)
        print(
            f"[CALLBACK-POOL] get_volume('vid-1') is get_volume('vid-1') -> {v1 is v2!r} "
            f"(same vid={v1.vid == v2.vid!r})"
        )

        ok = wiped and (z2.volumes["volatile"].ephemeral is False) and (v1 is not v2)
        print(f"RESULT: {'REPRODUCED' if ok else 'FAILED'}")
        return 0 if ok else 1
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())

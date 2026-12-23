#!/usr/bin/env python3
import os
import shutil
import sys
import tempfile

sys.path.insert(0, "<lanes>/QUBES-HARNESS-BATCH2/work")
import r44_env

r44_env.setup_r44_paths()

import qubes
import qubes.exc
import qubes.vm.appvm
import qubes.vm.dispvm


def main():
    print("=== Q44-G-0131-01: AppVM.active_template missing clone=False ===")
    print(f"[PROP] AppVM.active_template.clone = {qubes.vm.appvm.AppVM.active_template.clone!r}")
    print(f"[PROP] DispVM.active_template.clone = {qubes.vm.dispvm.DispVM.active_template.clone!r}")

    tmpdir = tempfile.mkdtemp(prefix="q44_0131_01_", dir="<lanes>/QUBES-HARNESS-BATCH2/work")
    try:
        xml_path = os.path.join(tmpdir, "qubes.xml")
        pool_dir = os.path.join(tmpdir, "pool")
        os.makedirs(pool_dir, exist_ok=True)

        minimal_xml = f"""<?xml version='1.0' encoding='utf-8'?>
<qubes version="3">
  <properties>
    <property name="default_pool">varlibqubes</property>
  </properties>
  <labels>
    <label id="label-1" color="0xcc0000">red</label>
  </labels>
  <pools>
    <pool name="varlibqubes" driver="file" dir_path="{pool_dir}"/>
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
        <property name="name">tpl1</property>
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
      <volume-config/>
    </domain>
    <domain id="domain-2" class="TemplateVM">
      <properties>
        <property name="name">tpl2</property>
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
      <volume-config/>
    </domain>
    <domain id="domain-3" class="AppVM">
      <properties>
        <property name="name">dvm-tpl</property>
        <property name="qid">3</property>
        <property name="uuid">00000000-0000-4000-8000-000000000003</property>
        <property name="label">red</property>
        <property name="template">tpl1</property>
        <property name="template_for_dispvms">True</property>
      </properties>
      <tags/>
      <features/>
      <devices class="block"/>
      <devices class="pci"/>
      <devices class="usb"/>
      <devices class="mic"/>
      <volume-config/>
    </domain>
  </domains>
</qubes>
"""
        with open(xml_path, "w") as f:
            f.write(minimal_xml)

        app = qubes.Qubes(xml_path, offline_mode=True)
        tpl2 = app.domains["tpl2"]
        dvm_tpl = app.domains["dvm-tpl"]

        dvm_tpl.is_halted = lambda: False
        dvm_tpl.template = tpl2
        print(
            f"[DEFERRED] dvm-tpl.template={dvm_tpl.template.name}, "
            f"dvm-tpl.active_template={dvm_tpl.active_template.name} "
            f"(class={dvm_tpl.active_template.klass})"
        )

        disp = app.add_new_vm(
            qubes.vm.dispvm.DispVM,
            name="disp1001",
            template=dvm_tpl,
            label=dvm_tpl.label,
            dispid=1001,
        )
        print(f"[CLONED] disp1001.template={disp.template.name} ({disp.template.klass})")
        print(f"[CLONED] disp1001.active_template={disp.active_template.name} ({disp.active_template.klass})")
        print(f"[CLONED] disp1001.property_is_default('active_template')={disp.property_is_default('active_template')}")

        try:
            _ = disp.active_template.template_for_dispvms
            print("[START-CHECK] UNEXPECTED: active_template has template_for_dispvms")
        except AttributeError as exc:
            print(f"[START-CHECK] AttributeError as in DispVM.start(): {exc}")

        try:
            _ = disp.active_template.get_feat_preload
        except AttributeError as exc:
            print(f"[CLEANUP-CHECK] AttributeError as in DispVM._preload_cleanup(): {exc}")

        app.save()
        with open(xml_path) as f:
            for line in f:
                if "active_template" in line or "disp1001" in line:
                    print(f"[XML] {line.strip()}")

        try:
            qubes.Qubes(xml_path, offline_mode=True)
            print("[RELOAD] UNEXPECTED: Qubes.load() succeeded!")
            return 1
        except qubes.exc.QubesPropertyValueError as exc:
            print(f"[RELOAD] CRASHED as expected: {type(exc).__name__}: {exc}")
            print("RESULT: REPRODUCED")
            return 0
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
import os
import shutil
import sys
import tempfile

sys.path.insert(0, "<lanes>/QUBES-HARNESS-BATCH2/work")
import r44_env

r44_env.setup_r44_paths()

import qubes
import qubes.vm
import qubes.ext.gui


def main():
    print("=== Q44-G-0129-02: Dotted VM name breaks Tags.add and bricks Qubes.load() ===")
    qubes.vm.validate_name(None, None, "a.b")
    print("[VALIDATE_NAME] validate_name('a.b') -> ACCEPTED")

    tmpdir = tempfile.mkdtemp(prefix="q44_0129_02_", dir="<lanes>/QUBES-HARNESS-BATCH2/work")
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
    <domain id="domain-2" class="AppVM">
      <properties>
        <property name="name">a.b</property>
        <property name="qid">2</property>
        <property name="uuid">00000000-0000-4000-8000-000000000002</property>
        <property name="label">red</property>
        <property name="template">tpl1</property>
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
        <property name="name">victim</property>
        <property name="qid">3</property>
        <property name="uuid">00000000-0000-4000-8000-000000000003</property>
        <property name="label">red</property>
        <property name="template">tpl1</property>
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
        victim = app.domains["victim"]
        ab = app.domains["a.b"]

        try:
            victim.guivm = ab
            print("[SET-GUIVM] UNEXPECTED: no exception raised!")
            return 1
        except ValueError as exc:
            print(f"[SET-GUIVM] Raised expected ValueError: {exc}")

        print(f"[IN-MEMORY] victim.guivm is STILL {victim.guivm.name!r} after ValueError")

        victim.features["test-benign"] = "1"
        app.save()
        with open(xml_path) as f:
            for line in f:
                if "guivm" in line:
                    print(f"[XML] {line.strip()}")

        try:
            qubes.Qubes(xml_path, offline_mode=True)
            print("[RELOAD] UNEXPECTED: Qubes.load() succeeded!")
            return 1
        except ValueError as exc:
            print(f"[RELOAD] CRASHED as expected on Qubes.load(): {type(exc).__name__}: {exc}")
            print("RESULT: REPRODUCED")
            return 0
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
import asyncio
import os
import shutil
import sys
import tempfile

sys.path.insert(0, "<lanes>/QUBES-HARNESS-BATCH2/work")
import r44_env

r44_env.setup_r44_paths()

import qubes
import qubes.api.admin
import qubes.config


async def run_test():
    print("=== Q44-G-0092-02 + Q44-G-0105-01: Backup.get_backup_summary / admin.backup.Info leak ===")
    tmpdir = tempfile.mkdtemp(prefix="q44_0092_02_", dir="<lanes>/QUBES-HARNESS-BATCH2/work")
    orig_profile_dir = qubes.config.backup_profile_dir
    try:
        xml_path = os.path.join(tmpdir, "qubes.xml")
        pool_dir = os.path.join(tmpdir, "pool")
        prof_dir = os.path.join(tmpdir, "profiles")
        os.makedirs(os.path.join(pool_dir, "appvms", "work"), exist_ok=True)
        os.makedirs(os.path.join(pool_dir, "appvms", "vault"), exist_ok=True)
        os.makedirs(prof_dir, exist_ok=True)

        with open(os.path.join(pool_dir, "appvms", "work", "private.img"), "wb") as f:
            f.write(b"W" * (1024 * 1024))
        with open(os.path.join(pool_dir, "appvms", "vault", "private.img"), "wb") as f:
            f.write(b"V" * (4 * 1024 * 1024))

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
      <properties>
        <property name="include_in_backups">False</property>
      </properties>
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
        <property name="include_in_backups">False</property>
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
        <property name="name">work</property>
        <property name="qid">2</property>
        <property name="uuid">00000000-0000-4000-8000-000000000002</property>
        <property name="label">red</property>
        <property name="template">tpl1</property>
        <property name="include_in_backups">True</property>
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
        <property name="name">vault</property>
        <property name="qid">3</property>
        <property name="uuid">00000000-0000-4000-8000-000000000003</property>
        <property name="label">red</property>
        <property name="template">tpl1</property>
        <property name="include_in_backups">True</property>
      </properties>
      <tags/>
      <features/>
      <devices class="block"/>
      <devices class="pci"/>
      <devices class="usb"/>
      <devices class="mic"/>
      <volume-config/>
    </domain>
    <domain id="domain-4" class="AppVM">
      <properties>
        <property name="name">hidden-excluded</property>
        <property name="qid">4</property>
        <property name="uuid">00000000-0000-4000-8000-000000000004</property>
        <property name="label">red</property>
        <property name="template">tpl1</property>
        <property name="include_in_backups">False</property>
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

        profile_yaml = """include:
  - work
  - vault
destination_vm: work
destination_path: /tmp
compression: false
passphrase_text: dummy
"""
        with open(os.path.join(prof_dir, "testprof.conf"), "w") as f:
            f.write(profile_yaml)

        qubes.config.backup_profile_dir = prof_dir
        app = qubes.Qubes(xml_path, offline_mode=True)
        work_vm = app.domains["work"]
        vault_vm = app.domains["vault"]
        vault_vm.is_running = lambda: True

        api = qubes.api.admin.QubesAdminAPI(
            app=app,
            src=b"work",
            method_name=b"admin.backup.Info",
            dest=b"dom0",
            arg=b"testprof",
        )
        api.fire_event_for_filter = lambda iterable, **kw: [work_vm]

        summary = await api.backup_info()
        print("[FILTERED_DOMAINS] allowed=['work'], hidden=['vault', 'hidden-excluded']")
        print("[ADMIN.BACKUP.INFO OUTPUT]")
        print(summary)

        leaked_name = "vault |" in summary
        leaked_running = "The VM is running" in summary
        leaked_total = "5.0 MiB" in summary
        hidden_excluded_omitted = "hidden-excluded" not in summary
        print(
            f"[CHECKS] leaked_vault_row={leaked_name}, leaked_running_state={leaked_running}, "
            f"leaked_unfiltered_total={leaked_total}, excluded_vm_properly_filtered={hidden_excluded_omitted}"
        )
        ok = leaked_name and leaked_running and leaked_total and hidden_excluded_omitted
        print(f"RESULT: {'REPRODUCED' if ok else 'FAILED'}")
        return 0 if ok else 1
    finally:
        qubes.config.backup_profile_dir = orig_profile_dir
        shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(asyncio.run(run_test()))

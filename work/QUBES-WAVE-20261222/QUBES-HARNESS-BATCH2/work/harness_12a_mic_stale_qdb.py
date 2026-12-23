#!/usr/bin/env python3
import asyncio
import os
import shutil
import sys
import tempfile

sys.path.insert(0, "<lanes>/QUBES-HARNESS-BATCH2/work")
import r44_env

r44_env.setup_r44_paths(include_usb=True, include_gui=True)

import qubes
import qubesguidaemon.mic


async def run_test():
    print("=== Q44-G-0020-04: mic.py stale /audio-input-config/<vm>=1 silently re-grants mic ===")
    tmpdir = tempfile.mkdtemp(prefix="q44_0020_04_", dir="<lanes>/QUBES-HARNESS-BATCH2/work")
    try:
        xml_path = os.path.join(tmpdir, "qubes.xml")
        pool_dir = os.path.join(tmpdir, "pool")
        os.makedirs(pool_dir, exist_ok=True)

        minimal_xml = f"""<?xml version='1.0' encoding='utf-8'?>
<qubes version="3">
  <properties>
    <property name="default_pool">varlibqubes</property>
    <property name="default_audiovm">dom0</property>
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
        <property name="name">work</property>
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
  </domains>
</qubes>
"""
        with open(xml_path, "w") as f:
            f.write(minimal_xml)

        r44_env.InMemoryQubesDB._stores.clear()
        app = qubes.Qubes(xml_path, offline_mode=True)
        dom0 = app.domains["dom0"]
        work = app.domains["work"]
        mic_ext = next(e for e in app._extensions if isinstance(e, qubesguidaemon.mic.MicDeviceExtension))
        mic_dev = mic_ext.get_device(app)

        running = True
        work.is_running = lambda: running
        work.is_halted = lambda: not running

        await mic_ext.on_device_pre_attach_mic(work, "device-pre-attach:mic", mic_dev, {})
        val_after_attach = dom0.untrusted_qdb.read("/audio-input-config/work")
        print(f"[PATH A: attach] dom0 /audio-input-config/work = {val_after_attach!r}")

        detach_events = []
        orig_fire_async = work.fire_event_async

        async def record_fire_async(event, **kwargs):
            detach_events.append((event, kwargs))
            return await orig_fire_async(event, **kwargs)

        work.fire_event_async = record_fire_async
        running = False
        await mic_ext.on_domain_shutdown(work, "domain-shutdown")
        await asyncio.sleep(0)

        val_after_shutdown = dom0.untrusted_qdb.read("/audio-input-config/work")
        attached_while_halted = list(work.devices["mic"].get_attached_devices())
        print(
            f"[PATH A: shutdown] emitted_events={[e[0] for e in detach_events]}, "
            f"dom0 /audio-input-config/work = {val_after_shutdown!r}, "
            f"attached_while_halted = {[str(d) for d in attached_while_halted]}"
        )

        work.audiovm = None
        running = True
        mic_ext.on_domain_qdb_create(work, "domain-qdb-create")
        work.audiovm = dom0
        val_after_path_a = dom0.untrusted_qdb.read("/audio-input-config/work")
        print(f"[PATH A: restart w/ audiovm='' then re-enable dom0] dom0 /audio-input-config/work = {val_after_path_a!r}")

        work.audiovm = None
        val_after_revoke = dom0.untrusted_qdb.read("/audio-input-config/work")
        del work.audiovm
        val_after_reset = dom0.untrusted_qdb.read("/audio-input-config/work")
        print(
            f"[PATH B: running audiovm='' then property-reset] "
            f"after_revoke={val_after_revoke!r}, after_reset(audiovm={work.audiovm.name})={val_after_reset!r}"
        )

        ok = (
            val_after_attach == b"1"
            and "device-detach:mic" in [e[0] for e in detach_events]
            and val_after_shutdown == b"1"
            and len(attached_while_halted) == 1
            and val_after_path_a == b"1"
            and val_after_revoke == b"1"
            and val_after_reset == b"1"
        )
        print(f"RESULT: {'REPRODUCED' if ok else 'FAILED'}")
        return 0 if ok else 1
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(asyncio.run(run_test()))

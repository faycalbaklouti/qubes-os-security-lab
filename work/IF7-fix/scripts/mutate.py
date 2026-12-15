import sys
p = "qubes/storage/zfs.py"
s = open(p, encoding="utf-8").read()
M = {
 "M1-no-remove-hook": ('''        ret = await self._remove_volume_and_derived()
        if "/" in self.volume:
            parent = Volume.make(self.volume.rsplit("/", 1)[0])
            await self.pool.accessor.remove_empty_dataset_async(
                parent,
                log=self.log,
            )
''', '''        ret = await self._remove_volume_and_derived()
'''),
 "M2-no-export-end-hook": ('''        await self._remove_volume_export_if_exists(suffix)
        await self.pool.accessor.remove_empty_dataset_async(
            self.exported_volume_name(),
            log=self.log,
        )
''', '''        await self._remove_volume_export_if_exists(suffix)
'''),
 "M3-no-clone-cache-ack": ('''            await zfs_async(*cmd, log=log)
            self._cache.invalidate_recursively(dest)
            self._ack_exists_nl(dest)
''', '''            await zfs_async(*cmd, log=log)
            self._cache.invalidate_recursively(dest)
'''),
}
old, new = M[sys.argv[1]]
n = s.count(old)
if n != 1:
    sys.exit(f"anchor count {n} for {sys.argv[1]}")
open(p, "w", encoding="utf-8").write(s.replace(old, new))
print(f"applied {sys.argv[1]}")

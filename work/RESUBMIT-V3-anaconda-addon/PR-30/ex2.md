It may trigger preloading disposables, and that needs to happend after
netvm is set (and running). Otherwise, depending on timing, setting
default netvm may fail (because it isn't running yet), or may require
changing netvm of already preloaded disposables later.

Make qubesd reload addons. This is most relevant on initial install, as
'webcam' device class is listed at this point, but qubesd doesn't have
the addon for it loaded yet (leading to various call failures).
But it's also relevant on update to load new addon version.

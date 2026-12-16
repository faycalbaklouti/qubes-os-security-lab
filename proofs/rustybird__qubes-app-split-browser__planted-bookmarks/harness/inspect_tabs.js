const win = Services.wm.getMostRecentWindow("navigator:browser");
const tabs = win.gBrowser.tabs.map((t, i) => {
  const b = t.linkedBrowser;
  const p = b.contentPrincipal;
  let principal = null;
  let originAttributes = null;
  if (p) {
    principal = p.isSystemPrincipal
      ? "[System Principal]"
      : p.isNullPrincipal
        ? "[Null Principal] " + p.origin
        : p.origin;
    originAttributes = p.originAttributes;
  }
  let chromeDocUri = null;
  let chromeDocElementCount = null;
  try {
    if (b.contentDocument) {
      chromeDocUri = b.contentDocument.documentURI;
      chromeDocElementCount = b.contentDocument.querySelectorAll("*").length;
    }
  } catch (e) {}
  return {
    i,
    uri: b.currentURI ? b.currentURI.spec : null,
    title: t.label,
    contentTitle: b.contentTitle,
    principal,
    isSystemPrincipal: p ? Boolean(p.isSystemPrincipal) : null,
    isNullPrincipal: p ? Boolean(p.isNullPrincipal) : null,
    originAttributes,
    process: b.remoteType || "parent (chrome)",
    chromeDocUri,
    chromeDocElementCount
  };
});

const consoleMsgs = Services.console
  .getMessageArray()
  .map(m => (m && m.message ? String(m.message) : ""))
  .filter(s => /BAD_URI|Security Error|CheckLoadURI|fixupAndLoadURI|sb\.js|Principal|May not load/i.test(s))
  .slice(-40);

return {
  app: Services.appinfo.name + " " + Services.appinfo.version,
  buildID: Services.appinfo.appBuildID,
  tabs,
  securityConsoleMessages: consoleMsgs
};

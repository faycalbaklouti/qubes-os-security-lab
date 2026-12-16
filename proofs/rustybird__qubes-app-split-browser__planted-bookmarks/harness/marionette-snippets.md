# Marionette scripts of the first run

These four Firefox scripts come unchanged from the first run's driver, which sent them through Marionette. Its client for that was [`mn.py`](mn.py). Marionette runs each script as a function body. The driver replaced each `%s` before sending it.

`SELECT_TAB_JS` selects a tab by URL prefix `%s` for a screenshot.

```js
const g = Services.wm.getMostRecentWindow('navigator:browser').gBrowser;
const t = g.tabs.find(t => t.linkedBrowser.currentURI.spec.startsWith('%s'));
if (t) { g.selectedTab = t; return 'SELECTED ' + t.linkedBrowser.currentURI.spec; }
return 'NO_TAB';
```

`ENGINE_NULL_JS` tests the browser alone by opening each URL in the JSON list `%s` with a null principal. The stock [ESR](../kvm-guest/tabs/tabs-principal-esr-stock-engine-null.json) and [Tor Browser](../kvm-guest/tabs/tabs-principal-tb-stock-engine-null.json) runs used it.

```js
const g = Services.wm.getMostRecentWindow('navigator:browser').gBrowser;
const p = Services.scriptSecurityManager.createNullPrincipal({});
const out = [];
for (const u of %s) {
  try { g.addTab(u, {skipAnimation: true, triggeringPrincipal: p, fromExternal: true}); out.push('ADDED ' + u); }
  catch (e) { out.push('THREW ' + u + ' ' + e); }
}
return out;
```

`print_js` prints the selected tab to PDF, as logged in [`patched-ascii.log`](../kvm-guest/logs/patched-ascii.log).

```js
const b = Services.wm.getMostRecentWindow('navigator:browser').gBrowser.selectedBrowser;
const ps = Cc['@mozilla.org/gfx/printsettings-service;1'].getService(Ci.nsIPrintSettingsService).createNewPrintSettings();
ps.outputDestination = Ci.nsIPrintSettings.kOutputDestinationFile;
ps.toFileName = '/tmp/u53-print-test.pdf';
ps.outputFormat = Ci.nsIPrintSettings.kOutputFormatPDF;
ps.printSilent = true;
return b.browsingContext.print(ps).then(() => 'PRINT_OK ' + b.currentURI.spec, e => 'PRINT_ERR ' + e);
```

`WAIT_GBROWSER_JS` reports whether the browser window has its first tab, as in the "gBrowser ready" lines of the `gap-*.log` runs.

```js
const w = Services.wm.getMostRecentWindow('navigator:browser');
if (w && w.gBrowser && w.gBrowser.tabs && w.gBrowser.tabs.length > 0) {
  return 'READY tabs=' + w.gBrowser.tabs.length + ' uri=' + w.gBrowser.selectedBrowser.currentURI.spec;
}
return 'NOT_READY';
```

Models used: code of the first run's driver by Claude Opus 5.5 and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.

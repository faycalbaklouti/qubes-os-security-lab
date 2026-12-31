#!/usr/bin/env python3
import base64, ctypes, ctypes.util, glob, os, signal, subprocess, sys, time

TAPB64 = 'I2RlZmluZSBfR05VX1NPVVJDRQojaW5jbHVkZSA8ZGxmY24uaD4KI2luY2x1ZGUgPHN0ZGludC5oPgojaW5jbHVkZSA8c3RkaW8uaD4KI2luY2x1ZGUgPHN0cmluZy5oPgoKc3RydWN0IG1zZ19oZHIgewogICAgdWludDMyX3QgdHlwZTsKICAgIHVpbnQzMl90IHdpbmRvdzsKICAgIHVpbnQzMl90IHVudHJ1c3RlZF9sZW47Cn07CgplbnVtIHsKICAgIE1TR19NSU4gPSAxMjMsCiAgICBNU0dfS0VZUFJFU1MsCiAgICBNU0dfQlVUVE9OLAogICAgTVNHX01PVElPTiwKICAgIE1TR19DUk9TU0lORywKICAgIE1TR19GT0NVUywKICAgIE1TR19SRVNJWkUsCiAgICBNU0dfQ1JFQVRFLAogICAgLyoqIERlc3Ryb3kgYSB3aW5kb3cuICBJbiB2ZXJzaW9uIDEuNCBhbmQgYmVsb3csIGl0IGlzIG9ubHkgc2VudCBieQogICAgICogdGhlIGFnZW50LiAgSW4gdmVyc2lvbiAxLjUgYW5kIGFib3ZlLCBpdCBpcyBzZW50IGJ5IHRoZSBkYWVtb24gdG8KICAgICAqIGFja25vd2xlZGdlIHdpbmRvdyBkZXN0cnVjdGlvbi4gIE5vIGJvZHkuICovCiAgICBNU0dfREVTVFJPWSwKICAgIE1TR19NQVAsCiAgICBNU0dfVU5NQVAsIC8vIDEzMwogICAgTVNHX0NPTkZJR1VSRSwKICAgIE1TR19NRk5EVU1QLAogICAgTVNHX1NITUlNQUdFLAogICAgTVNHX0NMT1NFLAogICAgTVNHX0VYRUNVVEUsCiAgICBNU0dfQ0xJUEJPQVJEX1JFUSwKICAgIE1TR19DTElQQk9BUkRfREFUQSwKICAgIE1TR19XTU5BTUUsCiAgICBNU0dfS0VZTUFQX05PVElGWSwKICAgIE1TR19ET0NLLCAvLyAxNDMKICAgIE1TR19XSU5ET1dfSElOVFMsCiAgICBNU0dfV0lORE9XX0ZMQUdTLAogICAgTVNHX1dNQ0xBU1MsCiAgICBNU0dfV0lORE9XX0RVTVAsCiAgICBNU0dfQ1VSU09SLAogICAgTVNHX1dJTkRPV19EVU1QX0FDSywKICAgIE1TR19DTElQQk9BUkRfREFUQV9JTUFHRSwKICAgIE1TR19NQVgsCn07CmVudW0gewogICAgV0lORE9XX0RVTVBfVFlQRV9HUkFOVF9SRUZTCn07CgpzdGF0aWMgaW50ICgqcmVhbF9yZWN2KSh2b2lkICosIHZvaWQgKiwgc2l6ZV90KSA9IE5VTEw7CnN0YXRpYyBGSUxFICpsb2dmID0gTlVMTDsKc3RhdGljIGludCBleHBlY3Rfa2V5bWFwID0gMDsKc3RhdGljIHVpbnQ4X3Qga21fYnVmWzMyXTsKc3RhdGljIHNpemVfdCBrbV9wb3MgPSAwOwoKc3RhdGljIHZvaWQgZW5zdXJlX2luaXQodm9pZCkgewogICAgaWYgKCFyZWFsX3JlY3YpIHJlYWxfcmVjdiA9IGRsc3ltKFJUTERfTkVYVCwgImxpYnZjaGFuX3JlYWQiKTsKICAgIGlmICghbG9nZikgewogICAgICAgIGxvZ2YgPSBmb3BlbigiL3RtcC92Y2hhbl9rZXltYXAubG9nIiwgImEiKTsKICAgICAgICBpZiAobG9nZikgc2V0dmJ1Zihsb2dmLCBOVUxMLCBfSU9MQkYsIDApOwogICAgfQp9CgppbnQgbGlidmNoYW5fcmVhZCh2b2lkICpjdHJsLCB2b2lkICpkYXRhLCBzaXplX3Qgc2l6ZSkgewogICAgZW5zdXJlX2luaXQoKTsKICAgIGludCByID0gcmVhbF9yZWN2KGN0cmwsIGRhdGEsIHNpemUpOwogICAgaWYgKHIgPiAwICYmIGxvZ2YpIHsKICAgICAgICBpZiAoZXhwZWN0X2tleW1hcCkgewogICAgICAgICAgICBzaXplX3QgdGFrZSA9IChzaXplX3QpcjsKICAgICAgICAgICAgaWYgKGttX3BvcyArIHRha2UgPiAzMikgdGFrZSA9IDMyIC0ga21fcG9zOwogICAgICAgICAgICBtZW1jcHkoa21fYnVmICsga21fcG9zLCBkYXRhLCB0YWtlKTsKICAgICAgICAgICAga21fcG9zICs9IHRha2U7CiAgICAgICAgICAgIGlmIChrbV9wb3MgPT0gMzIpIHsKICAgICAgICAgICAgICAgIGZwcmludGYobG9nZiwgIlZDSEFOX01TR19LRVlNQVBfTk9USUZZIGtleWNvZGVzPSIpOwogICAgICAgICAgICAgICAgaW50IGFueSA9IDA7CiAgICAgICAgICAgICAgICBmb3IgKGludCBrYyA9IDA7IGtjIDwgMjU2OyBrYysrKSB7CiAgICAgICAgICAgICAgICAgICAgaWYgKGttX2J1ZltrYyAvIDhdICYgKDF1IDw8IChrYyAlIDgpKSkgewogICAgICAgICAgICAgICAgICAgICAgICBmcHJpbnRmKGxvZ2YsICIlcyVkIiwgYW55ID8gIiwiIDogIiIsIGtjKTsKICAgICAgICAgICAgICAgICAgICAgICAgYW55ID0gMTsKICAgICAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICB9CiAgICAgICAgICAgICAgICBpZiAoIWFueSkgZnByaW50Zihsb2dmLCAiTk9ORSIpOwogICAgICAgICAgICAgICAgZnByaW50Zihsb2dmLCAiXG4iKTsKICAgICAgICAgICAgICAgIGV4cGVjdF9rZXltYXAgPSAwOwogICAgICAgICAgICAgICAga21fcG9zID0gMDsKICAgICAgICAgICAgfQogICAgICAgIH0gZWxzZSBpZiAociA9PSAoaW50KXNpemVvZihzdHJ1Y3QgbXNnX2hkcikpIHsKICAgICAgICAgICAgc3RydWN0IG1zZ19oZHIgaDsKICAgICAgICAgICAgbWVtY3B5KCZoLCBkYXRhLCBzaXplb2YoaCkpOwogICAgICAgICAgICBpZiAoaC50eXBlID09IE1TR19LRVlNQVBfTk9USUZZICYmIGgudW50cnVzdGVkX2xlbiA9PSAzMikgewogICAgICAgICAgICAgICAgZXhwZWN0X2tleW1hcCA9IDE7CiAgICAgICAgICAgICAgICBrbV9wb3MgPSAwOwogICAgICAgICAgICB9IGVsc2UgaWYgKGgudHlwZSA9PSBNU0dfRk9DVVMpIHsKICAgICAgICAgICAgICAgIGZwcmludGYobG9nZiwgIlZDSEFOX01TR19GT0NVUyB3aW49MHgleFxuIiwgaC53aW5kb3cpOwogICAgICAgICAgICB9IGVsc2UgaWYgKGgudHlwZSA9PSBNU0dfQ1JPU1NJTkcpIHsKICAgICAgICAgICAgICAgIGZwcmludGYobG9nZiwgIlZDSEFOX01TR19DUk9TU0lORyB3aW49MHgleFxuIiwgaC53aW5kb3cpOwogICAgICAgICAgICB9IGVsc2UgaWYgKGgudHlwZSA9PSBNU0dfS0VZUFJFU1MpIHsKICAgICAgICAgICAgICAgIGZwcmludGYobG9nZiwgIlZDSEFOX01TR19LRVlQUkVTUyB3aW49MHgleFxuIiwgaC53aW5kb3cpOwogICAgICAgICAgICB9IGVsc2UgaWYgKGgudHlwZSA9PSBNU0dfQlVUVE9OKSB7CiAgICAgICAgICAgICAgICBmcHJpbnRmKGxvZ2YsICJWQ0hBTl9NU0dfQlVUVE9OIHdpbj0weCV4XG4iLCBoLndpbmRvdyk7CiAgICAgICAgICAgIH0KICAgICAgICB9CiAgICB9CiAgICByZXR1cm4gcjsKfQo='
VB64 = 'aW1wb3J0IGN0eXBlcywgY3R5cGVzLnV0aWwsIG9zLCBzeXMsIHRpbWUKb3MuZW52aXJvbi5zZXRkZWZhdWx0KCJESVNQTEFZIiwgIjowIikKeDExID0gY3R5cGVzLmNkbGwuTG9hZExpYnJhcnkoY3R5cGVzLnV0aWwuZmluZF9saWJyYXJ5KCJYMTEiKSkKY2xhc3MgWEtleUV2ZW50KGN0eXBlcy5TdHJ1Y3R1cmUpOgogICAgX2ZpZWxkc18gPSBbKCJ0eXBlIiwgY3R5cGVzLmNfaW50KSwgKCJzZXJpYWwiLCBjdHlwZXMuY191bG9uZyksICgic2VuZF9ldmVudCIsIGN0eXBlcy5jX2ludCksCiAgICAgICAgICAgICAgICAoImRpc3BsYXkiLCBjdHlwZXMuY192b2lkX3ApLCAoIndpbmRvdyIsIGN0eXBlcy5jX3Vsb25nKSwgKCJyb290IiwgY3R5cGVzLmNfdWxvbmcpLAogICAgICAgICAgICAgICAgKCJzdWJ3aW5kb3ciLCBjdHlwZXMuY191bG9uZyksICgidGltZSIsIGN0eXBlcy5jX3Vsb25nKSwgKCJ4IiwgY3R5cGVzLmNfaW50KSwgKCJ5IiwgY3R5cGVzLmNfaW50KSwKICAgICAgICAgICAgICAgICgieF9yb290IiwgY3R5cGVzLmNfaW50KSwgKCJ5X3Jvb3QiLCBjdHlwZXMuY19pbnQpLCAoInN0YXRlIiwgY3R5cGVzLmNfdWludCksCiAgICAgICAgICAgICAgICAoImtleWNvZGUiLCBjdHlwZXMuY191aW50KSwgKCJzYW1lX3NjcmVlbiIsIGN0eXBlcy5jX2ludCldCmNsYXNzIFhCdXR0b25FdmVudChjdHlwZXMuU3RydWN0dXJlKToKICAgIF9maWVsZHNfID0gWygidHlwZSIsIGN0eXBlcy5jX2ludCksICgic2VyaWFsIiwgY3R5cGVzLmNfdWxvbmcpLCAoInNlbmRfZXZlbnQiLCBjdHlwZXMuY19pbnQpLAogICAgICAgICAgICAgICAgKCJkaXNwbGF5IiwgY3R5cGVzLmNfdm9pZF9wKSwgKCJ3aW5kb3ciLCBjdHlwZXMuY191bG9uZyksICgicm9vdCIsIGN0eXBlcy5jX3Vsb25nKSwKICAgICAgICAgICAgICAgICgic3Vid2luZG93IiwgY3R5cGVzLmNfdWxvbmcpLCAoInRpbWUiLCBjdHlwZXMuY191bG9uZyksICgieCIsIGN0eXBlcy5jX2ludCksICgieSIsIGN0eXBlcy5jX2ludCksCiAgICAgICAgICAgICAgICAoInhfcm9vdCIsIGN0eXBlcy5jX2ludCksICgieV9yb290IiwgY3R5cGVzLmNfaW50KSwgKCJzdGF0ZSIsIGN0eXBlcy5jX3VpbnQpLAogICAgICAgICAgICAgICAgKCJidXR0b24iLCBjdHlwZXMuY191aW50KSwgKCJzYW1lX3NjcmVlbiIsIGN0eXBlcy5jX2ludCldCmNsYXNzIFhFdmVudChjdHlwZXMuVW5pb24pOgogICAgX2ZpZWxkc18gPSBbKCJ0eXBlIiwgY3R5cGVzLmNfaW50KSwgKCJ4a2V5IiwgWEtleUV2ZW50KSwgKCJ4YnV0dG9uIiwgWEJ1dHRvbkV2ZW50KSwgKCJwYWQiLCBjdHlwZXMuY19sb25nICogMjQpXQoKeDExLlhPcGVuRGlzcGxheS5hcmd0eXBlcyA9IFtjdHlwZXMuY19jaGFyX3BdCngxMS5YT3BlbkRpc3BsYXkucmVzdHlwZSA9IGN0eXBlcy5jX3ZvaWRfcAp4MTEuWERlZmF1bHRSb290V2luZG93LmFyZ3R5cGVzID0gW2N0eXBlcy5jX3ZvaWRfcF0KeDExLlhEZWZhdWx0Um9vdFdpbmRvdy5yZXN0eXBlID0gY3R5cGVzLmNfdWxvbmcKeDExLlhDcmVhdGVTaW1wbGVXaW5kb3cuYXJndHlwZXMgPSBbY3R5cGVzLmNfdm9pZF9wLCBjdHlwZXMuY191bG9uZywgY3R5cGVzLmNfaW50LCBjdHlwZXMuY19pbnQsIGN0eXBlcy5jX3VpbnQsIGN0eXBlcy5jX3VpbnQsIGN0eXBlcy5jX3VpbnQsIGN0eXBlcy5jX3Vsb25nLCBjdHlwZXMuY191bG9uZ10KeDExLlhDcmVhdGVTaW1wbGVXaW5kb3cucmVzdHlwZSA9IGN0eXBlcy5jX3Vsb25nCngxMS5YU3RvcmVOYW1lLmFyZ3R5cGVzID0gW2N0eXBlcy5jX3ZvaWRfcCwgY3R5cGVzLmNfdWxvbmcsIGN0eXBlcy5jX2NoYXJfcF0KeDExLlhTZWxlY3RJbnB1dC5hcmd0eXBlcyA9IFtjdHlwZXMuY192b2lkX3AsIGN0eXBlcy5jX3Vsb25nLCBjdHlwZXMuY19sb25nXQp4MTEuWE1hcFdpbmRvdy5hcmd0eXBlcyA9IFtjdHlwZXMuY192b2lkX3AsIGN0eXBlcy5jX3Vsb25nXQp4MTEuWEZsdXNoLmFyZ3R5cGVzID0gW2N0eXBlcy5jX3ZvaWRfcF0KeDExLlhQZW5kaW5nLmFyZ3R5cGVzID0gW2N0eXBlcy5jX3ZvaWRfcF0KeDExLlhQZW5kaW5nLnJlc3R5cGUgPSBjdHlwZXMuY19pbnQKeDExLlhOZXh0RXZlbnQuYXJndHlwZXMgPSBbY3R5cGVzLmNfdm9pZF9wLCBjdHlwZXMuUE9JTlRFUihYRXZlbnQpXQp4MTEuWFF1ZXJ5S2V5bWFwLmFyZ3R5cGVzID0gW2N0eXBlcy5jX3ZvaWRfcCwgY3R5cGVzLmNfdm9pZF9wXQoKZCA9IHgxMS5YT3BlbkRpc3BsYXkoTm9uZSkKYXNzZXJ0IGQsICJndWVzdCBYT3BlbkRpc3BsYXkgZmFpbGVkIgpyb290ID0geDExLlhEZWZhdWx0Um9vdFdpbmRvdyhkKQp3MSA9IHgxMS5YQ3JlYXRlU2ltcGxlV2luZG93KGQsIHJvb3QsIDYwLCAxNDAsIDE4MCwgMTgwLCAwLCAwLCAweGZmZmZmZikKdzIgPSB4MTEuWENyZWF0ZVNpbXBsZVdpbmRvdyhkLCByb290LCA2MjAsIDE0MCwgMTgwLCAxODAsIDAsIDAsIDB4ZWVlZWVlKQp4MTEuWFN0b3JlTmFtZShkLCB3MSwgYiJvYnMtdzEiKQp4MTEuWFN0b3JlTmFtZShkLCB3MiwgYiJvYnMtdzIiKQptYXNrID0gKDE8PDApfCgxPDwxKXwoMTw8Mil8KDE8PDMpfCgxPDw0KXwoMTw8NSl8KDE8PDIxKQp4MTEuWFNlbGVjdElucHV0KGQsIHcxLCBtYXNrKQp4MTEuWFNlbGVjdElucHV0KGQsIHcyLCBtYXNrKQp4MTEuWE1hcFdpbmRvdyhkLCB3MSkKeDExLlhNYXBXaW5kb3coZCwgdzIpCngxMS5YRmx1c2goZCkKbG9nID0gb3BlbigiL3RtcC9ndWVzdF9ldmVudHMubG9nIiwgInciLCBidWZmZXJpbmc9MSkKbG9nLndyaXRlKGYiR1VFU1RfV0lORE9XUyB3MT0weHt3MTp4fSB3Mj0weHt3Mjp4fVxuIikKZXYgPSBYRXZlbnQoKQprbSA9IChjdHlwZXMuY191Ynl0ZSAqIDMyKSgpCndoaWxlIFRydWU6CiAgICB3aGlsZSB4MTEuWFBlbmRpbmcoZCk6CiAgICAgICAgeDExLlhOZXh0RXZlbnQoZCwgY3R5cGVzLmJ5cmVmKGV2KSkKICAgICAgICB0ID0gZXYudHlwZQogICAgICAgIGlmIHQgPT0gNDoKICAgICAgICAgICAgeDExLlhRdWVyeUtleW1hcChkLCBrbSkKICAgICAgICAgICAgc2hfZG93biA9IChrbVs1MCAvLyA4XSA+PiAoNTAgJSA4KSkgJiAxCiAgICAgICAgICAgIHduID0gIlcxIiBpZiBldi54YnV0dG9uLndpbmRvdyA9PSB3MSBlbHNlICJXMiIKICAgICAgICAgICAgbG9nLndyaXRlKGYiR1VFU1RfQlVUVE9OX1BSRVNTIHdpbj17d259IGJ1dHRvbj17ZXYueGJ1dHRvbi5idXR0b259IHN0YXRlPTB4e2V2LnhidXR0b24uc3RhdGU6eH0gc2hpZnRfbWFzaz17MSBpZiAoZXYueGJ1dHRvbi5zdGF0ZSAmIDEpIGVsc2UgMH0gZ3Vlc3Rfa2V5bWFwX3NoaWZ0X2Rvd249e3NoX2Rvd259XG4iKQogICAgICAgIGVsaWYgdCBpbiAoMiwgMyk6CiAgICAgICAgICAgIHduID0gIlcxIiBpZiBldi54a2V5LndpbmRvdyA9PSB3MSBlbHNlICJXMiIKICAgICAgICAgICAga24gPSAiS2V5UHJlc3MiIGlmIHQgPT0gMiBlbHNlICJLZXlSZWxlYXNlIgogICAgICAgICAgICBsb2cud3JpdGUoZiJHVUVTVF97a24udXBwZXIoKX0gd2luPXt3bn0ga2V5Y29kZT17ZXYueGtleS5rZXljb2RlfSBzdGF0ZT0weHtldi54a2V5LnN0YXRlOnh9XG4iKQogICAgICAgIGVsaWYgdCA9PSA3OgogICAgICAgICAgICB4MTEuWFF1ZXJ5S2V5bWFwKGQsIGttKQogICAgICAgICAgICBzaF9kb3duID0gKGttWzUwIC8vIDhdID4+ICg1MCAlIDgpKSAmIDEKICAgICAgICAgICAgYV9kb3duID0gKGttWzM4IC8vIDhdID4+ICgzOCAlIDgpKSAmIDEKICAgICAgICAgICAgd24gPSAiVzEiIGlmIGV2LnhidXR0b24ud2luZG93ID09IHcxIGVsc2UgIlcyIgogICAgICAgICAgICBsb2cud3JpdGUoZiJHVUVTVF9FTlRFUiB3aW49e3dufSBndWVzdF9rZXltYXBfc2hpZnRfZG93bj17c2hfZG93bn0gZ3Vlc3Rfa2V5bWFwX2FfZG93bj17YV9kb3dufVxuIikKICAgIHRpbWUuc2xlZXAoMC4wMSkK'
FOCB64 = 'aW1wb3J0IGN0eXBlcywgY3R5cGVzLnV0aWwsIG9zLCB0aW1lCm9zLmVudmlyb24uc2V0ZGVmYXVsdCgiRElTUExBWSIsICI6MCIpCngxMSA9IGN0eXBlcy5jZGxsLkxvYWRMaWJyYXJ5KGN0eXBlcy51dGlsLmZpbmRfbGlicmFyeSgiWDExIikpCngxMS5YT3BlbkRpc3BsYXkuYXJndHlwZXMgPSBbY3R5cGVzLmNfY2hhcl9wXQp4MTEuWE9wZW5EaXNwbGF5LnJlc3R5cGUgPSBjdHlwZXMuY192b2lkX3AKeDExLlhEZWZhdWx0Um9vdFdpbmRvdy5hcmd0eXBlcyA9IFtjdHlwZXMuY192b2lkX3BdCngxMS5YRGVmYXVsdFJvb3RXaW5kb3cucmVzdHlwZSA9IGN0eXBlcy5jX3Vsb25nCngxMS5YQ3JlYXRlU2ltcGxlV2luZG93LmFyZ3R5cGVzID0gW2N0eXBlcy5jX3ZvaWRfcCwgY3R5cGVzLmNfdWxvbmcsIGN0eXBlcy5jX2ludCwgY3R5cGVzLmNfaW50LCBjdHlwZXMuY191aW50LCBjdHlwZXMuY191aW50LCBjdHlwZXMuY191aW50LCBjdHlwZXMuY191bG9uZywgY3R5cGVzLmNfdWxvbmddCngxMS5YQ3JlYXRlU2ltcGxlV2luZG93LnJlc3R5cGUgPSBjdHlwZXMuY191bG9uZwp4MTEuWFN0b3JlTmFtZS5hcmd0eXBlcyA9IFtjdHlwZXMuY192b2lkX3AsIGN0eXBlcy5jX3Vsb25nLCBjdHlwZXMuY19jaGFyX3BdCngxMS5YTWFwV2luZG93LmFyZ3R5cGVzID0gW2N0eXBlcy5jX3ZvaWRfcCwgY3R5cGVzLmNfdWxvbmddCngxMS5YRmx1c2guYXJndHlwZXMgPSBbY3R5cGVzLmNfdm9pZF9wXQpkID0geDExLlhPcGVuRGlzcGxheShOb25lKQphc3NlcnQgZCwgImZvYyBYT3BlbkRpc3BsYXkgZmFpbGVkIgpyb290ID0geDExLlhEZWZhdWx0Um9vdFdpbmRvdyhkKQp3ID0geDExLlhDcmVhdGVTaW1wbGVXaW5kb3coZCwgcm9vdCwgMzQwLCAxNDAsIDE4MCwgMTgwLCAwLCAwLCAweGNjY2NjYykKeDExLlhTdG9yZU5hbWUoZCwgdywgYiJmb2MtbWFpbiIpCngxMS5YTWFwV2luZG93KGQsIHcpCngxMS5YRmx1c2goZCkKd2hpbGUgVHJ1ZTogdGltZS5zbGVlcCgxKQo='

p_new = None

def sh(cmd, check=True, timeout=180):
    r = subprocess.run(cmd, shell=True, text=True, capture_output=True, timeout=timeout)
    if check and r.returncode != 0:
        raise RuntimeError(f"cmd failed ({r.returncode}): {cmd}\nstdout={r.stdout}\nstderr={r.stderr}")
    return r.stdout

xf_pid = sh("pgrep -n xfwm4").strip()
for item in open(f"/proc/{xf_pid}/environ", "rb").read().split(b"\x00"):
    if item.startswith(b"DISPLAY=") or item.startswith(b"XAUTHORITY="):
        k, v = item.decode().split("=", 1)
        os.environ[k] = v
os.environ.setdefault("DISPLAY", ":0")
if "XAUTHORITY" not in os.environ:
    for cand in ["/run/lightdm/user/xauthority", "/home/user/.Xauthority"] + glob.glob("/var/run/lightdm/*/:0"):
        if os.path.exists(cand):
            os.environ["XAUTHORITY"] = cand
            break

def unlock_screensaver():
    sh("loginctl unlock-sessions 2>/dev/null || true", check=False)
    sh("runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus xfce4-screensaver-command -d >/dev/null 2>&1 || true", check=False)
    sh("xset s off -dpms >/dev/null 2>&1 || true", check=False)

def qrun(vm, inner, user="user", timeout=60, check=True):
    cmd = f"timeout --foreground {timeout} qvm-run -p -u {user} {vm} {subprocess.list2cmdline([inner])} </dev/null"
    return sh(cmd, check=check, timeout=timeout + 15)

def cleanup():
    global p_new
    if p_new is not None and p_new.poll() is None:
        try:
            p_new.terminate()
            p_new.wait(timeout=5)
        except Exception:
            try: p_new.kill()
            except Exception: pass
    for v in ("ta-km-obs", "ta-km-foc", "ta-km-attacker", "ta-km-victim"):
        subprocess.run(f"qvm-kill {v} >/dev/null 2>&1 || true", shell=True)
        subprocess.run(f"qvm-remove -f {v} >/dev/null 2>&1 || true", shell=True, timeout=60)
    subprocess.run("rm -f /tmp/qubes-guid-patched /tmp/dom0_live_209.py /tmp/patched_guid_209.err", shell=True)

try:
    unlock_screensaver()
    print("=== ENVIRONMENT ===", flush=True)
    print(sh("date -u; cat /etc/qubes-release; rpm -q qubes-gui-dom0 xfwm4 xen-hypervisor").strip(), flush=True)
    ksm = open("/sys/kernel/mm/ksm/run").read().strip() if os.path.exists("/sys/kernel/mm/ksm/run") else "absent"
    print(f"DOM0_KSM={ksm}", flush=True)
    print(sh("sha256sum /usr/bin/qubes-guid /tmp/qubes-guid-patched").strip(), flush=True)
    print(sh("runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus xfce4-screensaver-command -q || true").strip(), flush=True)

    for v in ("ta-km-obs", "ta-km-foc", "ta-km-attacker", "ta-km-victim"):
        subprocess.run(f"qvm-kill {v} >/dev/null 2>&1 || true; qvm-remove -f {v} >/dev/null 2>&1 || true", shell=True)
    tpl = sh("qubes-prefs default_template").strip()
    print(f"=== CREATE THROWAWAY APP VMs (template={tpl}) ===", flush=True)
    sh(f"qvm-create --class AppVM --template {tpl} --label green --property netvm='' ta-km-foc")
    sh(f"qvm-create --class AppVM --template {tpl} --label red --property netvm='' ta-km-obs")
    sh("qvm-start ta-km-foc && qvm-start ta-km-obs", timeout=240)
    time.sleep(4)

    pinfo = sh("pgrep -a -f 'qubes-guid.*ta-km-obs'").strip().splitlines()[0]
    print("INITIAL_OBS_GUID:", pinfo, flush=True)

    print("=== INSTALL vchan_tap.so AND GUEST X11 LISTENER IN ta-km-obs ===", flush=True)
    qrun("ta-km-obs", f"printf '%s' '{TAPB64}' | base64 -d > /tmp/vchan_tap.c && gcc -shared -fPIC -O2 /tmp/vchan_tap.c -o /tmp/vchan_tap.so -ldl", user="root", timeout=60)
    qrun("ta-km-obs", "mkdir -p /etc/systemd/system/qubes-gui-agent.service.d && printf '[Service]\\nEnvironment=LD_PRELOAD=/tmp/vchan_tap.so\\n' > /etc/systemd/system/qubes-gui-agent.service.d/tap.conf && rm -f /tmp/vchan_keymap.log && systemctl daemon-reload && systemctl restart qubes-gui-agent", user="root", timeout=60)
    time.sleep(3)

    qrun("ta-km-obs", f"printf '%s' '{VB64}' | base64 -d > /tmp/guest_listen.py", user="user")
    qrun("ta-km-foc", f"printf '%s' '{FOCB64}' | base64 -d > /tmp/foc_win.py && systemd-run --user --setenv=DISPLAY=:0 --unit=foc-win python3 /tmp/foc_win.py", user="user")

    x11 = ctypes.cdll.LoadLibrary(ctypes.util.find_library("X11"))
    xtst = ctypes.cdll.LoadLibrary(ctypes.util.find_library("Xtst"))
    x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
    x11.XOpenDisplay.restype = ctypes.c_void_p
    x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
    x11.XDefaultRootWindow.restype = ctypes.c_ulong
    x11.XSync.argtypes = [ctypes.c_void_p, ctypes.c_int]
    x11.XGrabKeyboard.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
    x11.XGrabKeyboard.restype = ctypes.c_int
    x11.XUngrabKeyboard.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
    xtst.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]
    xtst.XTestFakeMotionEvent.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int, ctypes.c_ulong]
    xtst.XTestFakeButtonEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]

    dpy = x11.XOpenDisplay(None)
    assert dpy, "dom0 XOpenDisplay failed"
    root = x11.XDefaultRootWindow(dpy)
    x11.XSync(dpy, 0)

    def key(kc, down):
        xtst.XTestFakeKeyEvent(dpy, kc, 1 if down else 0, 0)
        x11.XSync(dpy, 0)

    def move(x, y):
        xtst.XTestFakeMotionEvent(dpy, -1, int(x), int(y), 0)
        x11.XSync(dpy, 0)

    def click(btn=1):
        xtst.XTestFakeButtonEvent(dpy, btn, 1, 0)
        x11.XSync(dpy, 0)
        time.sleep(0.05)
        xtst.XTestFakeButtonEvent(dpy, btn, 0, 0)
        x11.XSync(dpy, 0)

    def find_win(sub):
        for _ in range(30):
            out = sh("wmctrl -l -G")
            for line in out.splitlines():
                if sub in line:
                    parts = line.split()
                    wid = int(parts[0], 16)
                    x, y, w, h = map(int, parts[2:6])
                    return wid, x + w // 2, y + h // 2
            time.sleep(0.3)
        raise RuntimeError(f"window {sub} not found in:\n{out}")

    def mark(msg):
        qrun("ta-km-obs", f"printf 'MARK %s\\n' {subprocess.list2cmdline([msg])} >> /tmp/vchan_keymap.log", user="root")
        qrun("ta-km-obs", f"printf 'MARK %s\\n' {subprocess.list2cmdline([msg])} >> /tmp/guest_events.log", user="user")

    def run_suite(phase):
        unlock_screensaver()
        print(f"\n============================================================", flush=True)
        print(f"=== PHASE: {phase} ===", flush=True)
        print(f"============================================================", flush=True)
        qrun("ta-km-obs", "systemctl --user stop obs-listen >/dev/null 2>&1 || true; systemctl --user reset-failed obs-listen >/dev/null 2>&1 || true; rm -f /tmp/guest_events.log; systemd-run --user --setenv=DISPLAY=:0 --unit=obs-listen python3 /tmp/guest_listen.py", user="user")
        qrun("ta-km-obs", ": > /tmp/vchan_keymap.log", user="root")
        time.sleep(2.5)
        fwid, _, _ = find_win("foc-main")
        w1id, _, _ = find_win("obs-w1")
        w2id, _, _ = find_win("obs-w2")
        # Keep all three test windows above background dom0 windows and placed side-by-side
        for wid, xpos in [(w1id, 60), (fwid, 340), (w2id, 620)]:
            sh(f"wmctrl -i -r 0x{wid:x} -b add,above")
            sh(f"wmctrl -i -r 0x{wid:x} -e 0,{xpos},140,180,180")
        time.sleep(0.5)
        fwid, fx, fy = find_win("foc-main")
        w1id, w1x, w1y = find_win("obs-w1")
        w2id, w2x, w2y = find_win("obs-w2")
        print(f"DOM0_WINDOWS foc=0x{fwid:x}@({fx},{fy}) obs_w1=0x{w1id:x}@({w1x},{w1y}) obs_w2=0x{w2id:x}@({w2x},{w2y})", flush=True)

        move(fx, fy); click(1); sh(f"wmctrl -i -a 0x{fwid:x}"); time.sleep(0.4)
        print("FOCUSED_BEFORE:", sh("xprop -id $(xdotool getwindowfocus) _QUBES_VMNAME WM_NAME").strip().replace("\n", " | "), flush=True)

        # Scenario 1: Unfocused pointer crossing while s, e, c, r, t, Shift_L+s held in foc-main
        mark("SCENARIO_1_UNFOCUSED_HOVER_TYPING")
        for name, kcs in [("s", [39]), ("e", [26]), ("c", [54]), ("r", [27]), ("t", [28]), ("Shift_L+s", [50, 39])]:
            move(fx, fy); time.sleep(0.08)
            mark(f"other_qube_held={name}")
            for kc in kcs: key(kc, True)
            time.sleep(0.06)
            move(w1x, w1y); time.sleep(0.12)
            move(fx, fy); time.sleep(0.06)
            for kc in reversed(kcs): key(kc, False)
            time.sleep(0.08)

        # Scenario 2: @marmarek Shift+click on unfocused obs-w1
        move(fx, fy); sh(f"wmctrl -i -a 0x{fwid:x}"); time.sleep(0.3)
        mark("SCENARIO_2_UNFOCUSED_SHIFT_CLICK")
        key(50, True); time.sleep(0.08)
        move(w1x, w1y); time.sleep(0.12)
        click(1); time.sleep(0.15)
        key(50, False); time.sleep(0.15)

        # Scenario 3: @marmarek Shift-held drag from obs-w1 across foc-main into obs-w2
        move(w1x, w1y); click(1); sh(f"wmctrl -i -a 0x{w1id:x}"); time.sleep(0.3)
        mark("SCENARIO_3_SHIFT_DRAG_W1_ACROSS_OTHER_QUBE_TO_W2")
        key(50, True); time.sleep(0.1)
        move(fx, fy); sh(f"wmctrl -i -a 0x{fwid:x}"); time.sleep(0.15)
        move(w2x, w2y); time.sleep(0.18)
        key(50, False); time.sleep(0.12)

        # Scenario 4: Dom0 XGrabKeyboard while obs-w1 was previously the focus window
        move(w1x, w1y); click(1); sh(f"wmctrl -i -a 0x{w1id:x}"); time.sleep(0.3)
        print("FOCUSED_PRE_GRAB:", sh("xprop -id $(xdotool getwindowfocus) _QUBES_VMNAME WM_NAME").strip().replace("\n", " | "), flush=True)
        mark("SCENARIO_4_DOM0_XGRABKEYBOARD_WHILE_PREVIOUSLY_FOCUSED")
        move(fx, fy); time.sleep(0.08)
        grc = x11.XGrabKeyboard(dpy, root, 0, 1, 1, 0)
        x11.XSync(dpy, 0)
        time.sleep(0.12)
        print(f"XGRABKEYBOARD_RC={grc} XGETINPUTFOCUS_DURING_GRAB=" + sh("xdotool getwindowfocus").strip() + f" (obs_w1={w1id})", flush=True)
        assert grc == 0, f"XGrabKeyboard failed with rc={grc}"
        for name, kcs in [("grab_s", [39]), ("grab_Shift_L+e", [50, 26])]:
            mark(name)
            for kc in kcs: key(kc, True)
            time.sleep(0.06)
            move(w1x, w1y); time.sleep(0.12)
            move(fx, fy); time.sleep(0.06)
            for kc in reversed(kcs): key(kc, False)
            time.sleep(0.08)
        x11.XUngrabKeyboard(dpy, 0)
        x11.XSync(dpy, 0)
        time.sleep(0.15)

        # Scenario 5: Focused sibling window EnterNotify while 'a' (38) held + normal typing 'b' (56), 'x' (53)
        move(w1x, w1y); click(1); sh(f"wmctrl -i -a 0x{w1id:x}"); time.sleep(0.3)
        mark("SCENARIO_5_FOCUSED_SIBLING_ENTER_AND_TYPING")
        key(38, True); time.sleep(0.1)
        move(w2x, w2y); time.sleep(0.15)
        key(38, False); time.sleep(0.1)
        for kc in (56, 53):
            key(kc, True); time.sleep(0.05); key(kc, False); time.sleep(0.08)

        print(f"--- VCHAN LOG ({phase}) ---", flush=True)
        print(qrun("ta-km-obs", "cat /tmp/vchan_keymap.log", user="root").strip(), flush=True)
        print(f"--- GUEST X11 EVENT LOG ({phase}) ---", flush=True)
        print(qrun("ta-km-obs", "cat /tmp/guest_events.log", user="user").strip(), flush=True)

    run_suite("BEFORE_STOCK_QUBES_GUID_4.3.18-1")

    print("\n=== SWAP ONLY ta-km-obs qubes-guid TO /tmp/qubes-guid-patched ===", flush=True)
    pinfo = sh("pgrep -a -f 'qubes-guid.*ta-km-obs'").strip().splitlines()[0]
    old_pid = int(pinfo.split()[0])
    cmdline = open(f"/proc/{old_pid}/cmdline", "rb").read().rstrip(b"\x00").split(b"\x00")
    args = ["/tmp/qubes-guid-patched"] + [a.decode() for a in cmdline[1:] if a != b"-q"]
    if "-f" not in args:
        args.insert(1, "-f")
    print(f"OLD_PID={old_pid} NEW_ARGS={args}", flush=True)
    # Stop guest gui-agent BEFORE starting /tmp/qubes-guid-patched so initial handshake connects cleanly without xside.c:5212 reconnect execv("/usr/bin/qubes-guid")
    qrun("ta-km-obs", "systemctl --user stop obs-listen >/dev/null 2>&1 || true", user="user", check=False)
    qrun("ta-km-obs", "systemctl stop qubes-gui-agent", user="root", timeout=60)
    subprocess.run(f"kill -TERM {old_pid} 2>/dev/null || true", shell=True)
    time.sleep(1.0)
    errf = open("/tmp/patched_guid_209.err", "w")
    p_new = subprocess.Popen(args, stdin=subprocess.DEVNULL, stdout=errf, stderr=errf, close_fds=True)
    time.sleep(1.5)
    qrun("ta-km-obs", "systemctl start qubes-gui-agent", user="root", timeout=60)
    time.sleep(3.0)
    assert p_new.poll() is None, open("/tmp/patched_guid_209.err").read()
    exe_before = os.readlink(f"/proc/{p_new.pid}/exe")
    print(f"VERIFIED_PATCHED_PID={p_new.pid} EXE={exe_before}", flush=True)
    assert exe_before == "/tmp/qubes-guid-patched", f"Expected /tmp/qubes-guid-patched, got {exe_before}"

    run_suite("AFTER_PATCHED_QUBES_GUID_a8e89d5c9039")
    exe_after = os.readlink(f"/proc/{p_new.pid}/exe")
    print(f"END_PATCHED_ALIVE={p_new.poll() is None} PID={p_new.pid} END_EXE={exe_after}", flush=True)
    assert exe_after == "/tmp/qubes-guid-patched", f"Expected /tmp/qubes-guid-patched at end, got {exe_after}"
    print("=== LIVE_PR209_R2_SUCCESS ===", flush=True)
finally:
    cleanup()
    rem = subprocess.run("qvm-ls --raw-list | grep '^ta-km-' || echo NONE", shell=True, text=True, capture_output=True).stdout.strip()
    rpmv = subprocess.run("rpm -V qubes-gui-dom0 || true", shell=True, text=True, capture_output=True).stdout.strip()
    print(f"CLEANUP_VERIFIED_TA_KM={rem} RPM_V={rpmv or 'CLEAN'}", flush=True)

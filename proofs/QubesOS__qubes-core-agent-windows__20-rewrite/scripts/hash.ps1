foreach ($f in 'open-url.exe', 'vm-file-editor.exe') {
    $p = "C:\Program Files\Qubes Tools\qubes-rpc-services\$f"
    '{0} sha256: {1} ver={2}' -f $f, (Get-FileHash $p).Hash.ToLower(), (Get-Item $p).VersionInfo.FileVersion
}

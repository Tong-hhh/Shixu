param([switch]$Gnu)
$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot '..')
try {
    $version = (Get-Content package.json -Raw | ConvertFrom-Json).version
    $options = @('--bundles','nsis')
    if ($Gnu) {
        # GNU links the WebView2 loader dynamically. MSVC links it into the EXE.
        $options += @('--config','scripts/windows-gnu.json')
    }
    & npm.cmd run tauri build -- @options
    if ($LASTEXITCODE -ne 0) { throw 'Tauri build failed' }
    $release = Resolve-Path 'src-tauri/target/release'
    $process = Start-Process -FilePath "$release/shixu.exe" -ArgumentList '--smoke-test' -WindowStyle Hidden -PassThru
    if (-not $process.WaitForExit(30000)) {
        $process.Kill()
        throw 'WebView startup timeout'
    }
    if ($process.ExitCode -ne 0) { throw "Startup failed: $($process.ExitCode)" }
    $product = (Get-Content src-tauri/tauri.conf.json -Encoding utf8 -Raw | ConvertFrom-Json).productName
    $setup = @(Get-Item -LiteralPath "$release/bundle/nsis/${product}_${version}_x64-setup.exe")
    if ($setup.Count -ne 1) { throw "Expected one Windows x64 installer for $version" }
    New-Item -ItemType Directory -Force build | Out-Null
    $name = "Shixu-$version-windows-x64-setup.exe"
    Copy-Item -LiteralPath $setup[0].FullName -Destination "build/$name"
    $hash = (Get-FileHash -Algorithm SHA256 "build/$name").Hash.ToLowerInvariant()
    "$hash  $name" | Set-Content -Encoding ascii "build/$name.sha256"
    Write-Output "build/$name"
} finally {
    Pop-Location
}

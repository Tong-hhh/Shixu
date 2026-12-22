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
    for ($attempt = 1; $attempt -le 3; $attempt++) {
        & npm.cmd run tauri build -- @options 2>&1 | Tee-Object -Variable output
        if ($LASTEXITCODE -eq 0) { break }
        $details = ($output | Select-Object -Last 12) -join "`n"
        if ($attempt -eq 3 -or $details -notmatch 'download|timed out|connection reset|HTTP.*(429|5\d\d)') {
            throw "Tauri build failed`n$details"
        }
        Start-Sleep -Seconds (5 * $attempt)
    }
    $release = Resolve-Path 'src-tauri/target/release'
    $process = Start-Process -FilePath "$release/shixu.exe" -ArgumentList '--smoke-test' -WindowStyle Hidden -PassThru
    if (-not $process.WaitForExit(60000)) {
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
} catch {
    if ($env:GITHUB_ACTIONS) {
        $message = $_.Exception.Message.Replace('%','%25').Replace("`r",'%0D').Replace("`n",'%0A')
        Write-Host "::error title=Windows packaging::$message"
    }
    throw
} finally {
    Pop-Location
}

<#
.SYNOPSIS
Erstellt und prueft ein Offline-Paket fuer cc65 9ffab1f1a.
Packages and validates cc65 revision 9ffab1f1a offline.
.DESCRIPTION
Package exportiert nur den festgelegten Upstream-Commit. Preflight prueft
Quellen und Laufdateien. Run baut frisch und protokolliert die Ergebnisse.
Package exports only the pinned upstream commit. Preflight checks sources
and runner assets. Run builds fresh sources and records results.
.PARAMETER Mode
Package, Preflight oder Run. Package, Preflight or Run.
.PARAMETER PackageDirectory
Neuer Paketordner bei Package, vorhandener Paketordner sonst.
New package directory for Package, existing directory otherwise.
.PARAMETER Repository
Lokale Git-Quelle und Vorbereitungsquellen, nur fuer Package.
Local Git repository and preparation sources, for Package only.
.PARAMETER ToolchainBin
Vorhandene native MinGW-w64-Toolchain mit gcc.exe und ar.exe.
Installed native MinGW-w64 toolchain with gcc.exe and ar.exe.
.PARAMETER HostBits
Erwartete Zeiger- und size_t-Breite, 32 oder 64.
Expected pointer and size_t width, 32 or 64.
.PARAMETER OutputRoot
Ausgabeordner fuer neue Laufverzeichnisse, ohne Leerzeichen.
Output location for new run directories, without spaces.
.PARAMETER Jobs
Anzahl Make-Jobs. Number of make jobs.
.PARAMETER FocusedOnly
Nur die 18 Divisionslaeufe, kein vollstaendiger Profilnachweis.
Only the 18 division runs, without full profile acceptance.
.PARAMETER MacSmoke
Expliziter macOS-Ablauftest, kein Windows-Nachweis.
Explicit macOS workflow smoke test, without Windows evidence.
.EXAMPLE
pwsh -NoProfile -File ./Invoke-CC65DivisionValidation.ps1 -Mode Preflight
.EXAMPLE
pwsh -NoProfile -File ./Invoke-CC65DivisionValidation.ps1 -ToolchainBin C:/mingw64/bin -HostBits 64 -OutputRoot C:/cc65-division-runs
#>
#Requires -Version 7.0
[CmdletBinding()]
param(
    [ValidateSet('Package','Preflight','Run')][string]$Mode = 'Run',
    [string]$PackageDirectory = $PSScriptRoot,
    [string]$Repository = (Split-Path $PSScriptRoot -Parent),
    [string]$ToolchainBin,
    [ValidateSet(32,64)][int]$HostBits = 64,
    [string]$OutputRoot,
    [ValidateRange(1,16)][int]$Jobs = 4,
    [switch]$FocusedOnly,
    [switch]$MacSmoke
)

function Invoke-CC65DivisionValidation {
    [CmdletBinding()]
    param(
        [ValidateSet('Package','Preflight','Run')][string]$Mode = 'Run',
        [string]$PackageDirectory = $PSScriptRoot,
        [string]$Repository = (Split-Path $PSScriptRoot -Parent),
        [string]$ToolchainBin,
        [ValidateSet(32,64)][int]$HostBits = 64,
        [string]$OutputRoot,
        [ValidateRange(1,16)][int]$Jobs = 4,
        [switch]$FocusedOnly,
        [switch]$MacSmoke
    )
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'
    $PSNativeCommandUseErrorActionPreference = $false
    $commit = '9ffab1f1a5a77742df564bad7f7cacfecf18b66d'
    $base = '568b49d4794efd9e65b376452a2ea2883dde4363'
    $sourceHashes = @{
        'src/cc65/expr.c'='40434B3841F5080EC61A05454DA2080989C701A86E2FF190DA045402C69F92E1'
        'test/val/divmod-conversion.c'='E91E1A6616F7EEBC2D648C92E6360B693F760FB303E046E0C2F8286725D985B9'
    }
    $assets = @(
        @('scripts/Invoke-CC65DivisionValidation.ps1','Invoke-CC65DivisionValidation.ps1'),
        @('scripts/Invoke-CC65DivisionValidation.sh','Invoke-CC65DivisionValidation.sh'),
        @('test/windows-division-validation/host-widths.c','host-widths.c'),
        @('docs/validation/windows-upstream-division.md','README.md'),
        @('docs/man/invoke-cc65-division-validation.1','invoke-cc65-division-validation.1')
    )
    $package = [IO.Path]::GetFullPath($PackageDirectory)
    if ($Mode -eq 'Package') {
        if (Test-Path -LiteralPath $package) { throw 'Package directory already exists.' }
        $parent = & git -C $Repository rev-parse "$commit^"
        if ($LASTEXITCODE -or $parent -ne $base) { throw 'Unexpected division commit parent.' }
        $paths = @(& git -C $Repository diff --name-only $base $commit)
        if ($LASTEXITCODE -or ($paths -join ',') -ne 'src/cc65/expr.c,test/val/divmod-conversion.c') {
            throw 'Unexpected division source scope.'
        }
        New-Item -ItemType Directory -Path (Join-Path $package 'sources') -Force | Out-Null
        & git -C $Repository archive --format=zip -o (Join-Path $package 'sources/division.zip') $commit
        if ($LASTEXITCODE) { throw 'Division source export failed.' }
        $hashes = [ordered]@{}
        foreach ($asset in $assets) {
            Copy-Item -LiteralPath (Join-Path $Repository $asset[0]) -Destination (Join-Path $package $asset[1])
            $hashes[$asset[1]] = (Get-FileHash (Join-Path $package $asset[1])).Hash
        }
        $sourceSha = (Get-FileHash (Join-Path $package 'sources/division.zip')).Hash
        @{
            format='cc65-local-component-inventory-1'; commit=$commit
            bundled=@(
                @{name='cc65 source'; version=$commit; file='sources/division.zip'; sha256=$sourceSha},
                @{name='validation runner, wrapper and ABI probe'; files=$hashes}
            )
            external=@('PowerShell 7','native GNU Make','native MinGW-w64 GCC and ar, x86/x64')
            note='Local component inventory; not an SPDX or CycloneDX conformance claim.'
        } | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $package 'components.json') -Encoding utf8
        $hashes['components.json'] = (Get-FileHash (Join-Path $package 'components.json')).Hash
        @{
            schemaVersion=1; kind='cc65-upstream-division'; commit=$commit; base=$base
            sourceZip='sources/division.zip'; sourceSha256=$sourceSha
            expectedRuns=18; checksPerRun=169; assets=$hashes
        } | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $package 'manifest.json') -Encoding utf8
        Write-Output "Package prepared / Paket vorbereitet: $package"
        return
    }
    $manifest = Get-Content -Raw (Join-Path $package 'manifest.json') | ConvertFrom-Json
    if ($manifest.schemaVersion -ne 1 -or $manifest.kind -ne 'cc65-upstream-division' -or
        $manifest.commit -ne $commit -or $manifest.base -ne $base -or
        $manifest.expectedRuns -ne 18 -or $manifest.checksPerRun -ne 169 -or
        $manifest.sourceZip -ne 'sources/division.zip') { throw 'Unexpected division manifest identity.' }
    $expectedAssets = @($assets | ForEach-Object { $_[1] }) + 'components.json'
    if ((@($manifest.assets.PSObject.Properties.Name | Sort-Object) -join ',') -ne
        (@($expectedAssets | Sort-Object) -join ',')) { throw 'Unexpected runner asset set.' }
    foreach ($asset in $manifest.assets.PSObject.Properties) {
        if ((Get-FileHash -LiteralPath (Join-Path $package $asset.Name)).Hash -ne $asset.Value) {
            throw "Asset checksum mismatch: $($asset.Name)"
        }
    }
    $sourceZip = Join-Path $package 'sources/division.zip'
    if ((Get-FileHash -LiteralPath $sourceZip).Hash -ne $manifest.sourceSha256) { throw 'Source checksum mismatch.' }
    $zip = [IO.Compression.ZipFile]::OpenRead($sourceZip)
    try {
        foreach ($path in $sourceHashes.Keys) {
            $entry = $zip.GetEntry($path)
            if (!$entry) { throw "Missing pinned source: $path" }
            $stream = $entry.Open()
            $sha = [Security.Cryptography.SHA256]::Create()
            try { $hash = [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','') }
            finally { $sha.Dispose(); $stream.Dispose() }
            if ($hash -ne $sourceHashes[$path]) { throw "Pinned source mismatch: $path" }
        }
    } finally { $zip.Dispose() }
    if ($Mode -eq 'Preflight') {
        Write-Output "Source $commit and all assets verified / Quelle und Laufdateien geprueft."
        return
    }
    if ($MacSmoke) {
        if (!$IsMacOS) { throw 'MacSmoke requires macOS.' }
    } elseif (!$IsWindows) { throw 'Run requires native Windows; use Preflight to inspect a package.' }
    if (!$OutputRoot) { $OutputRoot = Join-Path $package 'runs' }
    $OutputRoot = [IO.Path]::GetFullPath($OutputRoot)
    if ($OutputRoot -match '\s') { throw 'Use an output path without spaces, e.g. C:/cc65-division-runs.' }
    $run = Join-Path $OutputRoot ('run-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffZ') + '-' + [Guid]::NewGuid().ToString('N').Substring(0,8))
    New-Item -ItemType Directory -Path $run -Force | Out-Null
    $summary = [ordered]@{
        result='Incomplete'; commit=$commit; base=$base; sourceSha256=$manifest.sourceSha256
        windows=$IsWindows; macSmoke=[bool]$MacSmoke; focusedOnly=[bool]$FocusedOnly
        os=[Runtime.InteropServices.RuntimeInformation]::OSDescription
        processArchitecture=[string][Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture
        requestedHostBits=$HostBits; startedUtc=[DateTime]::UtcNow.ToString('o')
        build='NotRun'; focused='NotRun'; full='NotRun'; cases=0; checksPerRun=169; totalChecks=0
    }
    $rows = [Collections.Generic.List[object]]::new()
    $saved = @{}
    foreach ($key in 'PATH','CC65_HOME','CC65_INC','LD65_LIB','LD65_CFG','CA65_INC','CC65FLAGS','CROSS_COMPILE','MAKEFLAGS','MAKEFILES','GNUMAKEFLAGS','MFLAGS','USER_CFLAGS','CFLAGS','LDFLAGS','CC','AR') {
        $saved[$key] = [Environment]::GetEnvironmentVariable($key)
        if ($key -ne 'PATH') { [Environment]::SetEnvironmentVariable($key,$null) }
    }
    function Invoke-DivisionCommand([string]$Program, [string[]]$Arguments, [string]$Log) {
        & $Program @Arguments *> $Log
        $code = $LASTEXITCODE
        $rows.Add([pscustomobject]@{command=$Program; arguments=$Arguments -join ' '; exitCode=$code; log=$Log})
        if ($code -ne 0) { throw "Command failed ($code). See $Log" }
    }
    Push-Location $run
    try {
        if (!$MacSmoke) {
            if (!$ToolchainBin) { throw 'Provide ToolchainBin for native MinGW-w64 GCC and ar.' }
            $ToolchainBin = [IO.Path]::GetFullPath($ToolchainBin)
            $env:PATH = $ToolchainBin + [IO.Path]::PathSeparator + $env:PATH
            foreach ($exe in 'gcc.exe','ar.exe') {
                $resolved = (Get-Command $exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
                if (![StringComparer]::OrdinalIgnoreCase.Equals([IO.Path]::GetFullPath($resolved),(Join-Path $ToolchainBin $exe))) {
                    throw "Resolved $exe is outside the requested toolchain directory."
                }
            }
        }
        $gcc = if ($MacSmoke) {
            (Get-Command gcc -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
        } else { Join-Path $ToolchainBin 'gcc.exe' }
        $make = Get-Command mingw32-make,make -CommandType Application -ErrorAction SilentlyContinue |
            Select-Object -First 1 -ExpandProperty Source
        if (!$make -or ((& $make --version | Select-Object -First 1) -notmatch 'GNU Make')) { throw 'Native GNU Make is required.' }
        $triple = (& $gcc -dumpmachine) -join ''
        if ($LASTEXITCODE -or (!$MacSmoke -and $triple -notmatch 'mingw')) { throw 'Expected native MinGW compiler target.' }
        $summary.compiler = $gcc
        $summary.compilerTarget = $triple
        $summary.compilerVersion = (& $gcc --version | Select-Object -First 1)
        $summary.make = $make
        $summary.makeVersion = (& $make --version | Select-Object -First 1)
        $probe = Join-Path $run 'host-widths.exe'
        Invoke-DivisionCommand $gcc @((Join-Path $package 'host-widths.c'),'-o',$probe) (Join-Path $run 'probe-build.log')
        $widths = @((& $probe) -split ' ' | ForEach-Object { [int]$_ })
        if ($LASTEXITCODE -or $widths.Count -ne 5) { throw 'Host-width probe failed.' }
        $summary.widths = @{charBits=$widths[0]; intBits=$widths[1]; longBits=$widths[2]; sizeBits=$widths[3]; pointerBits=$widths[4]}
        if ($widths[0] -ne 8 -or $widths[1] -ne 32 -or $widths[3] -ne $HostBits -or $widths[4] -ne $HostBits -or
            (!$MacSmoke -and $widths[2] -ne 32)) { throw 'Measured ABI does not match the requested profile.' }
        $src = Join-Path $run 'source'
        [IO.Compression.ZipFile]::ExtractToDirectory($sourceZip,$src)
        Set-Location $src
        $flags = @("-j$Jobs",'BUILD_ID=division-9ffab1f1a')
        if (!$MacSmoke) { $flags += 'SHELL=cmd' }
        $buildFlags = @($flags) + 'USER_CFLAGS=-Werror'
        if ($MacSmoke) { $buildFlags[-1] = 'USER_CFLAGS=-Werror -Wno-error=deprecated-declarations' }
        $summary.build = 'Running'
        Invoke-DivisionCommand $make ($buildFlags + 'bin') (Join-Path $run 'build.log')
        Invoke-DivisionCommand $make ($flags + 'libtest') (Join-Path $run 'libtest.log')
        $summary.build = 'Passed'
        $summary.focused = 'Running'
        Invoke-DivisionCommand $make ($flags + @('-C','test/val','SOURCES=divmod-conversion.c')) (Join-Path $run 'focused.log')
        $summary.cases = @(Get-ChildItem (Join-Path $src 'testwrk/val') -Filter 'divmod-conversion.*.prg.out').Count
        if ($summary.cases -ne 18) { throw 'Expected 18 completed division runs.' }
        $summary.totalChecks = $summary.cases * 169
        $summary.focused = 'Passed'
        if (!$FocusedOnly) {
            $summary.full = 'Running'
            Invoke-DivisionCommand $make ($flags + 'test') (Join-Path $run 'full-test.log')
            $summary.full = 'Passed'
        }
        $summary.result = if ($MacSmoke) { 'MacSmokePassed' } elseif ($FocusedOnly) { 'WindowsFocusedPassed' } else { 'WindowsProfilePassed' }
    } catch {
        foreach ($phase in 'build','focused','full') { if ($summary[$phase] -eq 'Running') { $summary[$phase] = 'Failed' } }
        $summary.result = 'Failed'
        $summary.error = $_.Exception.Message
        throw
    } finally {
        Pop-Location
        foreach ($key in $saved.Keys) { [Environment]::SetEnvironmentVariable($key,$saved[$key]) }
        $summary.finishedUtc = [DateTime]::UtcNow.ToString('o')
        $summary | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $run 'summary.json') -Encoding utf8
        $rows | Export-Csv (Join-Path $run 'commands.csv') -Encoding utf8
        Write-Host "Results / Ergebnisse $run"
    }
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-CC65DivisionValidation @PSBoundParameters }

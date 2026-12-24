<#
.SYNOPSIS
Erstellt und prueft das Offline-Paket fuer fuenf cc65-Korrekturen.
Packages and validates five cc65 corrections offline.
.DESCRIPTION
Package exportiert exakte Git-Commits. Preflight prueft alle Pruefsummen.
Run baut jeden Stand frisch und schreibt lokale JSON-, CSV- und Logdateien.
Package exports exact Git commits. Preflight checks all input hashes.
Run builds each revision from scratch and writes local JSON, CSV and logs.
Der Export prueft Elterncommit und gemeinsame Basis auch bei Testnachtraegen.
Export checks the parent commit and shared base for test follow-ups too.
.PARAMETER Mode
Package, Preflight oder Run. Package, Preflight or Run.
.PARAMETER PackageDirectory
Neuer Paketordner bei Package, vorhandener Paketordner sonst.
New package directory for Package, existing package directory otherwise.
.PARAMETER Repository
Git-Quelle fuer Package. Git source used by Package.
.PARAMETER ToolchainBin
MinGW-w64-Verzeichnis mit gcc.exe und ar.exe, nur fuer Run auf Windows.
MinGW-w64 directory with gcc.exe and ar.exe, for Run on Windows.
.PARAMETER HostBits
Erwartete native Hostbreite 32 oder 64, gemessen mit einem C-Programm.
Expected native host width, 32 or 64, measured by a C program.
.PARAMETER OutputRoot
Ausgabeordner fuer neue Laufverzeichnisse, ohne Leerzeichen.
Output location for new run directories, without spaces.
.PARAMETER Jobs
Anzahl Make-Jobs. Number of make jobs.
.PARAMETER FocusedOnly
Nur gezielte Tests, kein vollstaendiger Windows-Profilnachweis.
Focused tests only, without full Windows profile acceptance.
.PARAMETER MacSmoke
Expliziter macOS-Ablauftest, erzeugt keinen Windows-Nachweis.
Explicit macOS workflow smoke test, without Windows evidence.
.EXAMPLE
pwsh -NoProfile -File scripts/Invoke-CC65FixValidation.ps1 -Mode Package -PackageDirectory /tmp/cc65-kit
.EXAMPLE
pwsh -NoProfile -File ./Invoke-CC65FixValidation.ps1 -ToolchainBin C:/mingw64/bin -HostBits 64 -OutputRoot C:/cc65-runs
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

function Invoke-CC65FixValidation {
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
    $package = [IO.Path]::GetFullPath($PackageDirectory)
    if ($Mode -eq 'Package') {
        if (Test-Path -LiteralPath $package) { throw 'Package directory already exists.' }
        $config = Get-Content -Raw (Join-Path $Repository 'docs/validation/windows-five-fixes.json') | ConvertFrom-Json
        New-Item -ItemType Directory -Path (Join-Path $package 'sources') -Force | Out-Null
        $fixes = @()
        foreach ($fix in $config.fixes) {
            $expectedParent = if ($fix.PSObject.Properties.Name -contains 'parent') { $fix.parent } else { $fix.base }
            if ($fix.id -notmatch '^[a-z0-9-]+$' -or $fix.commit -notmatch '^[a-f0-9]{40}$' -or
                $fix.base -notmatch '^[a-f0-9]{40}$' -or $expectedParent -notmatch '^[a-f0-9]{40}$') {
                throw 'Invalid source identity.'
            }
            $parent = & git -C $Repository rev-parse "$($fix.commit)^"
            if ($LASTEXITCODE -or $parent -ne $expectedParent) { throw "Unexpected parent for $($fix.id)" }
            & git -C $Repository merge-base --is-ancestor $fix.base $fix.commit
            if ($LASTEXITCODE) { throw "Unexpected base ancestry for $($fix.id)" }
            $zip = "sources/$($fix.id).zip"
            & git -C $Repository archive --format=zip -o (Join-Path $package $zip) $fix.commit
            if ($LASTEXITCODE) { throw "Source export failed for $($fix.id)" }
            $row = $fix | Select-Object *
            if ($row.PSObject.Properties.Name -notcontains 'parent') {
                $row | Add-Member -NotePropertyName parent -NotePropertyValue $expectedParent
            }
            $row | Add-Member -NotePropertyName sourceZip -NotePropertyValue $zip
            $row | Add-Member -NotePropertyName sourceSha256 -NotePropertyValue (Get-FileHash (Join-Path $package $zip)).Hash
            $fixes += $row
        }
        $assets = @(
            @('scripts/Invoke-CC65FixValidation.ps1','Invoke-CC65FixValidation.ps1'),
            @('scripts/Invoke-CC65FixValidation.sh','Invoke-CC65FixValidation.sh'),
            @('test/windows-fix-validation/host-widths.c','host-widths.c'),
            @('test/windows-fix-validation/fragment-guard.c','fragment-guard.c'),
            @('docs/validation/windows-five-fixes.md','README.md'),
            @('docs/man/invoke-cc65-fix-validation.1','invoke-cc65-fix-validation.1')
        )
        $hashes = [ordered]@{}
        foreach ($asset in $assets) {
            Copy-Item -LiteralPath (Join-Path $Repository $asset[0]) -Destination (Join-Path $package $asset[1])
            $hashes[$asset[1]] = (Get-FileHash (Join-Path $package $asset[1])).Hash
        }
        @{schemaVersion=1; fixes=$fixes; assets=$hashes} | ConvertTo-Json -Depth 8 |
            Set-Content (Join-Path $package 'manifest.json') -Encoding utf8
        Write-Output "Package prepared / Paket vorbereitet: $package"
        return
    }
    $manifest = Get-Content -Raw (Join-Path $package 'manifest.json') | ConvertFrom-Json
    if ($manifest.schemaVersion -ne 1 -or @($manifest.fixes).Count -ne 5) { throw 'Invalid package manifest.' }
    $identities = @($manifest.fixes.id | Sort-Object)
    if (($identities -join ',') -ne 'ar65,division,grc65,ld65,sp65') { throw 'Unexpected fix identities.' }
    foreach ($asset in $manifest.assets.PSObject.Properties) {
        if ($asset.Name -notmatch '^[A-Za-z0-9.-]+$' -or
            (Get-FileHash -LiteralPath (Join-Path $package $asset.Name)).Hash -ne $asset.Value) {
            throw "Asset checksum mismatch: $($asset.Name)"
        }
    }
    foreach ($fix in $manifest.fixes) {
        $parent = if ($fix.PSObject.Properties.Name -contains 'parent') { $fix.parent } else { $fix.base }
        if ($fix.commit -notmatch '^[a-f0-9]{40}$' -or
            $parent -notmatch '^[a-f0-9]{40}$' -or
            $fix.base -ne 'd4816793df20e829ba2f311483a3a1513c8d2733' -or
            $fix.id -notmatch '^[a-z0-9-]+$' -or $fix.sourceZip -ne "sources/$($fix.id).zip" -or
            (Get-FileHash -LiteralPath (Join-Path $package $fix.sourceZip)).Hash -ne $fix.sourceSha256) {
            throw "Source checksum mismatch: $($fix.id)"
        }
    }
    if ($Mode -eq 'Preflight') {
        Write-Output 'All five source exports and runner assets verified / Alle fuenf Quellen und Laufdateien geprueft.'
        return
    }
    if ($MacSmoke) {
        if (!$IsMacOS) { throw 'MacSmoke requires macOS.' }
    } elseif (!$IsWindows) { throw 'Run requires native Windows. Use Preflight to inspect a package.' }
    if (!$OutputRoot) { $OutputRoot = Join-Path $package 'runs' }
    $OutputRoot = [IO.Path]::GetFullPath($OutputRoot)
    if ($OutputRoot -match '\s') {
        throw 'Use an output path without spaces, e.g. C:/cc65-runs. The ar65 extraction Makefile uses an unquoted absolute path.'
    }
    $run = Join-Path $OutputRoot ('run-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssfffZ') + '-' + [Guid]::NewGuid().ToString('N').Substring(0,8))
    New-Item -ItemType Directory -Path $run -Force | Out-Null
    $summary = [ordered]@{
        result='Incomplete'; windows=$IsWindows; macSmoke=[bool]$MacSmoke
        os=[Runtime.InteropServices.RuntimeInformation]::OSDescription
        osArchitecture=[string][Runtime.InteropServices.RuntimeInformation]::OSArchitecture
        processArchitecture=[string][Runtime.InteropServices.RuntimeInformation]::ProcessArchitecture
        startedUtc=[DateTime]::UtcNow.ToString('o'); requestedHostBits=$HostBits
        focusedOnly=[bool]$FocusedOnly; fixes=@(); allocationGuard='NotRun'
    }
    $rows = [Collections.Generic.List[object]]::new()
    $saved = @{}
    foreach ($key in 'PATH','CC65_HOME','CC65_INC','LD65_LIB','LD65_CFG','CA65_INC','CC65FLAGS','CROSS_COMPILE','MAKEFLAGS','MAKEFILES','USER_CFLAGS','CFLAGS','LDFLAGS','CC','AR') {
        $saved[$key] = [Environment]::GetEnvironmentVariable($key)
        if ($key -ne 'PATH') { [Environment]::SetEnvironmentVariable($key,$null) }
    }
    function Invoke-CC65LoggedCommand([string]$Program, [string[]]$Arguments, [string]$Log) {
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
            foreach ($exe in 'gcc.exe','ar.exe') {
                if (!(Test-Path -LiteralPath (Join-Path $ToolchainBin $exe) -PathType Leaf)) { throw "Missing $exe in ToolchainBin" }
            }
            $env:PATH = $ToolchainBin + [IO.Path]::PathSeparator + $env:PATH
        }
        $gcc = (Get-Command gcc -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
        if (!$MacSmoke -and ![StringComparer]::OrdinalIgnoreCase.Equals(
            [IO.Path]::GetFullPath($gcc), (Join-Path $ToolchainBin 'gcc.exe'))) {
            throw 'Resolved GCC is outside the requested toolchain directory.'
        }
        $make = Get-Command mingw32-make,make -CommandType Application -ErrorAction SilentlyContinue |
            Select-Object -First 1 -ExpandProperty Source
        if (!$make -or ((& $make --version | Select-Object -First 1) -notmatch 'GNU Make')) { throw 'Native GNU Make is required.' }
        $triple = (& $gcc -dumpmachine) -join ''
        if (!$MacSmoke -and $triple -notmatch 'mingw') { throw "Expected native MinGW target, got $triple" }
        $summary.compiler = $gcc
        $summary.compilerTarget = $triple
        $summary.compilerVersion = (& $gcc --version | Select-Object -First 1)
        $summary.make = $make
        $summary.makeVersion = (& $make --version | Select-Object -First 1)
        $probe = Join-Path $run 'host-widths.exe'
        Invoke-CC65LoggedCommand $gcc @((Join-Path $package 'host-widths.c'),'-o',$probe) (Join-Path $run 'probe-build.log')
        $widths = @((& $probe) -split ' ' | ForEach-Object { [int]$_ })
        if ($LASTEXITCODE -or $widths.Count -ne 5) { throw 'Host-width probe failed.' }
        $summary.widths = @{charBits=$widths[0]; intBits=$widths[1]; longBits=$widths[2]; sizeBits=$widths[3]; pointerBits=$widths[4]}
        if ($widths[0] -ne 8 -or $widths[1] -ne 32 -or $widths[3] -ne $HostBits -or $widths[4] -ne $HostBits -or
            (!$MacSmoke -and $widths[2] -ne 32)) { throw 'Measured ABI does not match the requested profile.' }
        $flags = @("-j$Jobs",'BUILD_ID=local-validation')
        if (!$MacSmoke) { $flags += 'SHELL=cmd' }
        foreach ($fix in $manifest.fixes) {
            $src = Join-Path $run $fix.id
            [IO.Compression.ZipFile]::ExtractToDirectory((Join-Path $package $fix.sourceZip),$src)
            Set-Location $src
            $state = [pscustomobject]@{id=$fix.id; commit=$fix.commit; sourceSha256=$fix.sourceSha256; build='NotRun'; focused='NotRun'; full='NotRun'; cases=0; cliCases=0}
            $summary.fixes += $state
            Write-Host "Checking / Pruefung $($fix.id), $($fix.commit)"
            $buildFlags = @($flags) + @('USER_CFLAGS=-Werror')
            if ($MacSmoke) { $buildFlags[-1] = 'USER_CFLAGS=-Werror -Wno-error=deprecated-declarations' }
            Invoke-CC65LoggedCommand $make ($buildFlags + 'bin') (Join-Path $run "$($fix.id)-build.log")
            $state.build = 'Passed'
            Invoke-CC65LoggedCommand $make ($flags + 'libtest') (Join-Path $run "$($fix.id)-libtest.log")
            Invoke-CC65LoggedCommand $make ($flags + @($fix.focusArguments)) (Join-Path $run "$($fix.id)-focused.log")
            $state.cases = @(Get-ChildItem -LiteralPath (Join-Path $src $fix.caseDirectory) -Filter $fix.casePattern).Count
            if ($state.cases -ne $fix.expectedCases) { throw "Unexpected test count for $($fix.id)" }
            $state.focused = 'Passed'
            if ($fix.id -eq 'sp65') {
                $sp65Name = if ($MacSmoke) { 'sp65' } else { 'sp65.exe' }
                foreach ($pcx in Get-ChildItem (Join-Path $src 'testwrk/sp65') -Filter '*.pcx') {
                    Invoke-CC65LoggedCommand (Join-Path $src "bin/$sp65Name") @('--read',$pcx.FullName) (Join-Path $run "sp65-cli-$($pcx.BaseName).log")
                    ++$state.cliCases
                }
                if ($state.cliCases -ne 22) { throw 'Unexpected PCX CLI count.' }
            }
            if ($fix.id -eq 'ld65') {
                $guard = Join-Path $run 'fragment-guard.exe'
                $guardArguments = @('-I','src/common','-I','src/ld65',(Join-Path $package 'fragment-guard.c'),'src/ld65/fragment.c','-o',$guard)
                Invoke-CC65LoggedCommand $gcc $guardArguments (Join-Path $run 'guard-build.log')
                Invoke-CC65LoggedCommand $guard @() (Join-Path $run 'guard-controls.log')
                if ($widths[3] -eq 32) {
                    Invoke-CC65LoggedCommand $guard @('overflow') (Join-Path $run 'guard-overflow.log')
                    $summary.allocationGuard = 'Passed32Bit'
                } else { $summary.allocationGuard = 'NotApplicable64Bit' }
            }
            if (!$FocusedOnly) {
                Invoke-CC65LoggedCommand $make ($flags + 'test') (Join-Path $run "$($fix.id)-full.log")
                $state.full = 'Passed'
            }
        }
        $summary.result = if ($MacSmoke) { 'MacSmokePassed' } elseif ($FocusedOnly) { 'WindowsFocusedPassed' } else { 'WindowsProfilePassed' }
    } catch {
        $summary.result = 'Failed'
        $summary.error = $_.Exception.Message
        throw
    } finally {
        Pop-Location
        foreach ($key in $saved.Keys) { [Environment]::SetEnvironmentVariable($key,$saved[$key]) }
        $summary.finishedUtc = [DateTime]::UtcNow.ToString('o')
        $summary | ConvertTo-Json -Depth 8 | Set-Content (Join-Path $run 'summary.json') -Encoding utf8
        $rows | Export-Csv (Join-Path $run 'commands.csv') -Encoding utf8
        Write-Host "Results / Ergebnisse $run"
    }
}

if ($MyInvocation.InvocationName -ne '.') { Invoke-CC65FixValidation @PSBoundParameters }

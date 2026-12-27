# Windows PowerShell 5.1 launcher for the Astral setup sheet.
$ErrorActionPreference = 'Stop'
$setupDir = [IO.Directory]::GetParent($PSScriptRoot).FullName
$vehicleFolder = 'vehicles\qlourie_astral_r'

function Full-Path([string]$Path) {
    $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
}

function Read-Options([string[]]$Tokens) {
    $opts = @{}
    for ($i = 0; $i -lt $Tokens.Count; $i++) {
        $token = $Tokens[$i]
        switch -Regex ($token) {
            '^(-h|--help)$' { $opts.Help = $true }
            '^--force$' { $opts.Force = $true }
            '^--(game|user-folder|mod|output)$' {
                $key = $token.Substring(2)
                $i++
                if ($i -ge $Tokens.Count -or $Tokens[$i].StartsWith('--')) { throw "Missing path for $token." }
                $opts[$key] = Full-Path $Tokens[$i]
            }
            default {
                if ($token.StartsWith('-') -or $opts.ContainsKey('pc')) { throw "Unexpected argument: $token. Use --help." }
                $opts.pc = $token
            }
        }
    }
    return $opts
}

function Read-LauncherSettings {
    $paths = @($env:LOCALAPPDATA, (Join-Path $env:USERPROFILE 'AppData\Local')) | Select-Object -Unique
    foreach ($local in $paths) {
        $ini = Join-Path $local 'BeamNG\BeamNG.drive.ini'
        if (![IO.File]::Exists($ini)) { continue }
        $settings = @{}
        foreach ($line in [IO.File]::ReadLines($ini)) {
            if ($line -match '^\s*(installPath|userFolder)\s*=\s*(.+?)\s*$') {
                $settings[$Matches[1]] = $Matches[2].Trim('"')
            }
        }
        if ($settings.Count) { return $settings }
    }
    return @{}
}

function Find-UserFolder([string]$Explicit, [string]$PcPath) {
    if ($Explicit) {
        $current = Join-Path $Explicit 'current'
        if ([IO.Directory]::Exists($current)) { return $current }
        if ([IO.Directory]::Exists($Explicit) -and ((Split-Path $Explicit -Leaf) -eq 'current' -or
                [IO.Directory]::Exists((Join-Path $Explicit 'mods')))) { return $Explicit }
        throw "BeamNG user folder not found: $Explicit"
    }
    foreach ($start in @((Split-Path (Full-Path $PcPath) -Parent), $setupDir)) {
        $dir = [IO.DirectoryInfo]$start
        while ($dir) {
            if ($dir.Name -eq 'current' -and ([IO.Directory]::Exists((Join-Path $dir.FullName 'mods')) -or
                    [IO.Directory]::Exists((Join-Path $dir.FullName 'vehicles')))) { return $dir.FullName }
            $dir = $dir.Parent
        }
    }
    if ($launcherSettings.userFolder) {
        $saved = $launcherSettings.userFolder
        if ([IO.Directory]::Exists((Join-Path $saved 'current'))) { return (Join-Path $saved 'current') }
        if ([IO.Directory]::Exists((Join-Path $saved 'mods'))) { return $saved }
    }
    foreach ($suffix in @('BeamNG\BeamNG.drive\current', 'BeamNG.drive\current')) {
        $path = Join-Path $env:LOCALAPPDATA $suffix
        if ([IO.Directory]::Exists($path)) { return $path }
    }
}

function Test-Game([string]$Path) {
    ([IO.File]::Exists((Join-Path $Path 'Bin64\console.x64.exe')) -and
     [IO.File]::Exists((Join-Path $Path 'gameengine.zip')))
}

function Find-Game([string]$Explicit, [string]$UserDir) {
    if ($Explicit) {
        if (Test-Game $Explicit) { return $Explicit }
        throw "BeamNG physics console not found in $Explicit"
    }
    if ($launcherSettings.installPath -and (Test-Game $launcherSettings.installPath)) { return $launcherSettings.installPath }
    if ($UserDir) {
        $candidate = [IO.Path]::GetFullPath((Join-Path $UserDir '..\..\BeamNG.drive'))
        if (Test-Game $candidate) { return $candidate }
    }
    if (Test-Game $PWD.Path) { return $PWD.Path }
    $dir = [IO.DirectoryInfo]$setupDir
    while ($dir) {
        if (Test-Game $dir.FullName) { return $dir.FullName }
        $dir = $dir.Parent
    }
    $steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    foreach ($root in @($steam, (Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Steam')) | Where-Object { $_ }) {
        $libraries = @($root)
        $manifest = Join-Path $root 'steamapps\libraryfolders.vdf'
        if ([IO.File]::Exists($manifest)) {
            $entries = [regex]::Matches([IO.File]::ReadAllText($manifest), '"path"\s+"([^"]+)"')
            $libraries += @($entries | ForEach-Object { $_.Groups[1].Value.Replace('\\', '\') })
        }
        foreach ($library in $libraries) {
            $candidate = Join-Path $library 'steamapps\common\BeamNG.drive'
            if (Test-Game $candidate) { return $candidate }
        }
    }
    throw 'BeamNG.drive not found. Use --game with its installation folder.'
}

function Find-Mod([string]$Explicit, [string]$UserDir) {
    if ($Explicit) {
        if ([IO.Directory]::Exists((Join-Path $Explicit $vehicleFolder)) -or
            ([IO.File]::Exists($Explicit) -and [IO.Path]::GetExtension($Explicit) -eq '.zip')) { return $Explicit }
        throw '--mod expects an unpacked Astral folder or its release ZIP.'
    }
    $checkout = [IO.DirectoryInfo]$setupDir
    while ($checkout -and ![IO.Directory]::Exists((Join-Path $checkout.FullName $vehicleFolder))) {
        $checkout = $checkout.Parent
    }
    if ($UserDir) {
        $mods = Join-Path $UserDir 'mods'
        $found = @(Get-ChildItem -LiteralPath (Join-Path $mods 'unpacked') -Directory -ErrorAction SilentlyContinue |
            Where-Object { [IO.Directory]::Exists((Join-Path $_.FullName $vehicleFolder)) })
        if ($checkout -and $checkout.FullName -in $found.FullName) { return $checkout.FullName }
        if (!$found.Count) {
            $found = @(foreach ($dir in @($mods, (Join-Path $mods 'repo'))) {
                Get-ChildItem -LiteralPath $dir -Filter '*astral*.zip' -File -ErrorAction SilentlyContinue
            })
        }
        if ($found.Count -eq 1) { return $found[0].FullName }
        if ($found.Count -gt 1) { throw 'Multiple Astral mods found. Select the active version with --mod.' }
    }
    if ($checkout) { return $checkout.FullName }
    throw 'Astral not found. Select its unpacked folder or release ZIP with --mod.'
}

function Copy-PhysicsFiles([string]$Source, [string]$Current) {
    $extensions = @('.lua', '.json', '.jbeam', '.pc')
    if ([IO.Directory]::Exists($Source)) {
        $prefix = $Source.TrimEnd('\', '/') + '\'
        foreach ($folder in @('vehicles', 'lua')) {
            $base = Join-Path $Source $folder
            if (![IO.Directory]::Exists($base)) { continue }
            foreach ($item in (Get-ChildItem -LiteralPath $base -Recurse -File)) {
                if ($item.Extension -notin $extensions) { continue }
                $target = Join-Path $Current $item.FullName.Substring($prefix.Length)
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
                [IO.File]::Copy($item.FullName, $target)
            }
        }
    } else {
        $archive = [IO.Compression.ZipFile]::OpenRead($Source)
        try {
            foreach ($item in $archive.Entries) {
                $name = $item.FullName
                if ($name -notmatch '^(vehicles|lua)/' -or [IO.Path]::GetExtension($name) -notin $extensions) { continue }
                if ($name -match '[:\\]|(^|/)\.{1,2}(/|$)') { throw "Invalid path in mod ZIP: $name" }
                $target = [IO.Path]::GetFullPath((Join-Path $Current $name))
                if (!$target.StartsWith($Current + '\', [StringComparison]::OrdinalIgnoreCase)) { throw "Invalid path in mod ZIP: $name" }
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
                [IO.Compression.ZipFileExtensions]::ExtractToFile($item, $target, $false)
            }
        } finally { $archive.Dispose() }
    }
    $vehicle = Join-Path $Current $vehicleFolder
    if (![IO.Directory]::Exists($vehicle) -or !(Get-ChildItem -LiteralPath $vehicle -Filter '*.jbeam' -Recurse -File | Select-Object -First 1)) {
        throw "No Astral JBeam found in $Source"
    }
}

function Find-Config([string]$Name, [string]$UserDir, [string]$Current) {
    if (![IO.Path]::GetExtension($Name)) { $Name += '.pc' }
    if ([IO.Path]::GetExtension($Name) -ne '.pc') { throw 'Select a BeamNG .pc file.' }
    $choices = @((Full-Path $Name))
    if ($Name -eq [IO.Path]::GetFileName($Name)) {
        if ($UserDir) { $choices += Join-Path (Join-Path $UserDir $vehicleFolder) $Name }
        $choices += Join-Path (Join-Path $Current $vehicleFolder) $Name
    }
    foreach ($path in $choices) { if ([IO.File]::Exists($path)) { return $path } }
    throw "Configuration not found: $Name. Give the full path or use --user-folder."
}

function Invoke-Bench([string]$Game, [string]$Current, [string]$Work) {
    $ground = Join-Path $Current 'art\groundmodels.json'
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($ground))
    $archive = [IO.Compression.ZipFile]::OpenRead((Join-Path $Game 'gameengine.zip'))
    try {
        $entry = $archive.GetEntry('art/groundmodels.json')
        if (!$entry) { throw 'Missing art/groundmodels.json in gameengine.zip.' }
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $ground, $false)
    } finally { $archive.Dispose() }

    $fields = Join-Path $Current 'lua\common\astralSetupFields.lua'
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($fields))
    [IO.File]::Copy((Join-Path $PSScriptRoot 'fields.lua'), $fields, $true)
    $bench = Join-Path $Work 'bench.lua'
    [IO.File]::Copy((Join-Path $PSScriptRoot 'bench.lua'), $bench)
    $startInfo = New-Object Diagnostics.ProcessStartInfo
    $startInfo.FileName = Join-Path $Game 'Bin64\console.x64.exe'
    $startInfo.WorkingDirectory = $Game
    $startInfo.Arguments = '-userpath "{0}" file "{1}"' -f (Split-Path $Current -Parent), $bench
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $startInfo.StandardOutputEncoding = [Text.Encoding]::UTF8
    $startInfo.StandardErrorEncoding = [Text.Encoding]::UTF8
    Write-Host 'Measuring with BeamNG physics. Several coastdowns may take a few minutes.'
    $process = [Diagnostics.Process]::Start($startInfo)
    try {
        $lines = $process.StandardOutput.ReadToEndAsync()
        $errors = $process.StandardError.ReadToEndAsync()
        $clock = [Diagnostics.Stopwatch]::StartNew()
        while (!$process.WaitForExit(20000)) {
            if ($clock.Elapsed.TotalMinutes -ge 20) { throw 'Physics measurement timed out.' }
            Write-Host ('Measuring suspension and steering... {0:F0} s' -f $clock.Elapsed.TotalSeconds)
        }
        $result = Join-Path $Current 'astral_setup_result.json'
        if ($process.ExitCode -ne 0 -or ![IO.File]::Exists($result)) {
            $log = $lines.Result + [Environment]::NewLine + $errors.Result
            $logPath = $Work + '.log'
            [IO.File]::WriteAllText($logPath, $log)
            $reason = [regex]::Match($log, 'FATAL LUA ERROR: [^\n]*?:\d+: ([^\r\n]+)').Groups[1].Value
            throw "Physics measurement failed. $reason See $logPath"
        }
        return ([IO.File]::ReadAllText($result) | ConvertFrom-Json)
    } finally {
        if (!$process.HasExited) { $process.Kill(); $process.WaitForExit() }
        $process.Dispose()
    }
}

function Save-Setup([string]$Template, $Data, [System.Collections.IDictionary]$Values, [string]$OutputPath,
                    [bool]$Explicit, [bool]$Force) {
    $dir = [IO.Path]::GetDirectoryName($OutputPath)
    [void][IO.Directory]::CreateDirectory($dir)
    $stage = Join-Path $dir ('.astral-' + [guid]::NewGuid().ToString('N') + '.xlsx')
    try {
        Write-SetupWorkbook -Template $Template -Surface $Data.surface -Measurement $Data -Values $Values -Notes $Data.notes -OutputPath $stage
        $candidate = $OutputPath
        for ($number = 2; ; $number++) {
            try {
                if ($Force -and [IO.File]::Exists($candidate)) {
                    [IO.File]::Replace($stage, $candidate, [System.Management.Automation.Language.NullString]::Value)
                } else { [IO.File]::Move($stage, $candidate) }
                return $candidate
            } catch [IO.IOException] {
                if ($Explicit -or $Force -or ![IO.File]::Exists($candidate)) { throw }
                $name = [IO.Path]::GetFileNameWithoutExtension($OutputPath)
                $candidate = Join-Path $dir ("$name ($number).xlsx")
            }
        }
    } finally { if ([IO.File]::Exists($stage)) { [IO.File]::Delete($stage) } }
}

$work = $null
try {
    $opts = Read-Options $args
    if ($opts.Help) {
        Write-Host 'Astral_setup_sheet.cmd [saved.pc] [--game PATH] [--user-folder PATH] [--mod PATH] [--output FILE.xlsx] [--force]'
        Write-Host 'Drag a WRC17, Rally2 or Rally1 .pc onto the launcher, or enter its name. Results go to current\setup_sheets.'
        exit 0
    }
    $request = $opts.pc
    if (!$request) { $request = Read-Host 'Astral .pc name or path' }
    $request = $request.Trim().Trim('"')
    if (!$request) { throw 'A .pc filename is required.' }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    Add-Type -AssemblyName System.IO.Compression
    $launcherSettings = Read-LauncherSettings
    $userDir = Find-UserFolder $opts['user-folder'] $request
    $game = Find-Game $opts.game $userDir
    $mod = Find-Mod $opts.mod $userDir

    $tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
    # Some native JBeam reads fail near MAX_PATH even on long-path-enabled Windows.
    if ($userDir) {
        $userTemp = Join-Path $userDir 'temp'
        if ($userTemp.Length -lt $tempRoot.Length) { $tempRoot = $userTemp }
    }
    $work = Join-Path $tempRoot ('Astral-' + [guid]::NewGuid().ToString('N').Substring(0,16))
    $current = Join-Path $work 'current'
    [void][IO.Directory]::CreateDirectory($current)
    Copy-PhysicsFiles $mod $current
    $pc = Find-Config $request $userDir $current
    $stem = [IO.Path]::GetFileNameWithoutExtension($pc)
    $json = [IO.File]::ReadAllText($pc)
    $config = $json | ConvertFrom-Json
    if (($config.model -and $config.model -ne 'qlourie_astral_r') -or !($config.parts -or $config.partsTree)) {
        throw 'Select an Astral configuration with saved vehicle parts.'
    }
    $outputPath = $opts.output
    if (!$outputPath) {
        $base = if ($userDir) { $userDir } else { $PWD.Path }
        $outputPath = Join-Path (Join-Path $base 'setup_sheets') ($stem + '.xlsx')
    }
    if ([IO.Path]::GetExtension($outputPath) -ne '.xlsx') { throw 'The output must be an .xlsx file.' }
    foreach ($model in @('rally2', 'wrc17', 'rally1', 'wrc16', 'rx')) {
        if ($outputPath -eq (Join-Path $setupDir "setup_sheet_$model.xlsx")) { throw 'Choose an output separate from the master templates.' }
    }
    if ($opts.output -and !$opts.Force -and [IO.File]::Exists($outputPath)) {
        throw 'This output exists. Choose another --output path or use --force.'
    }
    [IO.File]::WriteAllText((Join-Path $current "$vehicleFolder\_setup_input.pc"), $json)
    $data = Invoke-Bench $game $current $work
    . (Join-Path $PSScriptRoot 'workbook.ps1')
    $values = @{}
    foreach ($field in $data.fields.PSObject.Properties) { $values[$field.Name] = $field.Value }
    if (!$values.ContainsKey('D7') -or !$values.ContainsKey('F7')) { throw 'Missing measured ride heights.' }
    $title = $config.Configuration
    if ($title -isnot [string] -or !$title.Trim() -or $title.StartsWith('vehiclesData.')) {
        $title = $stem
        if ($stem -match ('^{0}_{1}_(.+)$' -f $data.model, $data.surface)) {
            $trim = @{ wrc17 = 'WRC17'; rally2 = 'Rally2'; rally1 = 'Rally1' }[$data.model]
            $culture = [Globalization.CultureInfo]::InvariantCulture.TextInfo
            $title = $trim + ' ' + $culture.ToTitleCase($data.surface) + ' ' + $culture.ToTitleCase($Matches[1].Replace('_', ' ').ToLowerInvariant())
        } elseif ($data.model -eq 'rally1') {
            $title = switch ($stem) {
                'rally1_HY' { 'Rally1 2022 HY' }
                'rally1_ICE' { 'Rally1 2025 ICE' }
                'rally1_HY_tarmac_aux' { 'Rally1 2022 HY Tarmac' }
                default { $stem }
            }
        }
    }
    $values['B2'] = $title.Trim()
    $template = Join-Path $setupDir ('setup_sheet_' + $data.model + '.xlsx')
    $saved = Save-Setup $template $data $values $outputPath ([bool]$opts.output) ([bool]$opts.Force)
    Write-Host ('Tire positions at rest: {0} low, {1} high, {2} mixed front/rear, {3} rejected. Rolling samples: {4}' -f $data.lowN, $data.highN, $data.mixedN, ($data.invalidN + $data.outlierN), $data.rollingN)
    if (!$data.rollingN) { Write-Warning 'No 15 km/h reference. Static ride height passed all checks.' }
    Write-Host ('Ride height (front / rear) {0:F1} / {1:F1} mm' -f $values.D7, $values.F7)
    Write-Host "Saved $saved"
} catch {
    [Console]::Error.WriteLine('Setup sheet: ' + $_.Exception.Message)
    exit 1
} finally {
    if ($work -and [IO.Directory]::Exists($work)) {
        $cleanPath = [IO.Path]::GetFullPath($work)
        if ([IO.Path]::GetDirectoryName($cleanPath) -eq $tempRoot -and
            [IO.Path]::GetFileName($cleanPath) -match '^Astral-[a-f0-9]{16}$') {
            Remove-Item -LiteralPath $cleanPath -Recurse -Force
        }
    }
}

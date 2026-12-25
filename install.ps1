param(
    [switch]$Uninstall,
    [switch]$DryRun,
    [switch]$NoGrammarBuild,
    [switch]$Help,
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Editors
)

$ErrorActionPreference = "Stop"
$RootDir = Split-Path -Parent $MyInvocation.MyCommand.Path

function Show-Usage {
    Write-Host @"
Usage: .\install.ps1 [options] [editors...]

Editors:
  vscode     VS Code, VSCodium, Cursor, Windsurf (Abyss + Seal + abyssls)
  helix      Helix editor (Abyss tree-sitter + Seal + abyssls)
  neovim     Neovim (Abyss + Seal + abyssls, zero plugin manager needed)
  zed        Zed editor (dev extension for Abyss + Seal + abyssls)
  all        Install for all four editors

Options:
  -Uninstall        Remove installed Abyss editor integrations
  -DryRun           Show what would be done without changing files
  -NoGrammarBuild   Skip running 'hx --grammar fetch/build' for Helix
  -Help             Show this help message
"@
}

function Write-Header([string]$Mode) {
    Write-Host ""
    Write-Host "  Abyss Editors  ·  $Mode" -ForegroundColor White
    Write-Host "  ────────────────────────────────────────────────" -ForegroundColor DarkGray
}

function Write-Step([string]$Editor, [string]$Message) {
    Write-Host ("  ● {0,-9} {1}" -f $Editor, $Message) -ForegroundColor Cyan
}

function Write-Warn([string]$Editor, [string]$Message) {
    Write-Host ("  ! {0,-9} {1}" -f $Editor, $Message) -ForegroundColor Yellow
}

function Write-Done([string]$Message) {
    Write-Host "  ────────────────────────────────────────────────" -ForegroundColor DarkGray
    Write-Host "  ✓ $Message" -ForegroundColor Green
    Write-Host ""
}

function Find-Python {
    foreach ($cmd in @("python3", "python", "py")) {
        $found = Get-Command $cmd -ErrorAction SilentlyContinue
        if ($found) { return $found.Source }
    }
    return $null
}

function Find-Abyssls {
    $found = Get-Command "abyssls.exe" -ErrorAction SilentlyContinue
    if ($found) { return $found.Source }
    if ($env:ABYSS_INSTALL_DIR) {
        $cand = Join-Path $env:ABYSS_INSTALL_DIR "bin\abyssls.exe"
        if (Test-Path $cand) { return $cand }
    }
    $cand = Join-Path $env:USERPROFILE ".abyss\bin\abyssls.exe"
    if (Test-Path $cand) { return $cand }
    return ""
}

function Get-VsCodeClis {
    $clis = @()
    foreach ($cmd in @("code", "codium", "cursor", "windsurf")) {
        if (Get-Command $cmd -ErrorAction SilentlyContinue) {
            $clis += $cmd
        }
    }
    return $clis
}

function Get-HelixConfigDir {
    return Join-Path $env:APPDATA "helix"
}

function Get-NvimConfigDir {
    return Join-Path $env:LOCALAPPDATA "nvim"
}

function Get-ZedConfigDir {
    return Join-Path $env:APPDATA "Zed"
}

function Remove-LegacyVsCode {
    $extDir = Join-Path $env:USERPROFILE ".vscode\extensions"
    if (-not (Test-Path $extDir)) { return }
    $patterns = @("abyss-lang", "abyss-seal", "abyss.abyssls-client-*")
    foreach ($pattern in $patterns) {
        Get-ChildItem -Path $extDir -Filter $pattern -ErrorAction SilentlyContinue | ForEach-Object {
            if ($DryRun) {
                Write-Step "VS Code" "would remove legacy $($_.Name)"
            } else {
                Remove-Item -Recurse -Force $_.FullName
                Write-Step "VS Code" "removed legacy $($_.Name)"
            }
        }
    }
}

function Install-VsCode {
    $py = Find-Python
    if (-not $py) { throw "python is required to package the VS Code extension" }
    $vsDir = Join-Path $RootDir "vscode"
    $vsix = Join-Path $vsDir "abyss-lang.vsix"
    $nodeModules = Join-Path $vsDir "node_modules"
    if (-not (Test-Path $nodeModules)) {
        if (Get-Command "npm" -ErrorAction SilentlyContinue) {
            Write-Step "VS Code" "installing npm dependencies"
            if (-not $DryRun) {
                & npm --prefix $vsDir ci --omit=dev --silent
            }
        } else {
            Write-Warn "VS Code" "npm not found; packaging syntax highlighting without LSP client deps"
        }
    }
    $server = Find-Abyssls
    if ($DryRun) {
        Write-Step "VS Code" "would package $vsix"
    } else {
        & $py (Join-Path $vsDir "package_vscode.py") $vsDir --output $vsix --server $server
    }
    Remove-LegacyVsCode
    $clis = Get-VsCodeClis
    if ($clis.Count -gt 0) {
        foreach ($cli in $clis) {
            if ($DryRun) {
                Write-Step "VS Code" "would install $vsix via $cli"
            } else {
                & $cli --install-extension $vsix --force | Out-Null
                Write-Step "VS Code" "installed abyss-lang 0.2.0 via $cli"
            }
        }
    } else {
        $targetDir = Join-Path $env:USERPROFILE ".vscode\extensions\abyss.abyss-lang-0.2.0"
        if ($DryRun) {
            Write-Step "VS Code" "would extract to $targetDir"
        } else {
            if (Test-Path $targetDir) { Remove-Item -Recurse -Force $targetDir }
            New-Item -ItemType Directory -Force -Path $targetDir | Out-Null
            & $py -c "import sys, zipfile; z=zipfile.ZipFile(sys.argv[1]); [z.extract(n, sys.argv[2]) for n in z.namelist() if n.startswith('extension/')]" $vsix $targetDir
            Get-ChildItem (Join-Path $targetDir "extension") | Move-Item -Destination $targetDir
            Remove-Item -Recurse -Force (Join-Path $targetDir "extension")
            Write-Step "VS Code" "extracted to $targetDir"
        }
    }
}

function Uninstall-VsCode {
    foreach ($cli in (Get-VsCodeClis)) {
        foreach ($id in @("abyss.abyss-lang", "abyss.abyssls-client")) {
            if ($DryRun) {
                Write-Step "VS Code" "would uninstall $id via $cli"
            } else {
                & $cli --uninstall-extension $id *> $null
            }
        }
        Write-Step "VS Code" "uninstalled via $cli"
    }
    Remove-LegacyVsCode
    $extDir = Join-Path $env:USERPROFILE ".vscode\extensions"
    if (Test-Path $extDir) {
        Get-ChildItem -Path $extDir -Filter "abyss.abyss-lang-*" -ErrorAction SilentlyContinue | ForEach-Object {
            if (-not $DryRun) { Remove-Item -Recurse -Force $_.FullName }
        }
    }
    $vsix = Join-Path $RootDir "vscode\abyss-lang.vsix"
    if ((Test-Path $vsix) -and (-not $DryRun)) { Remove-Item -Force $vsix }
}

function Install-Helix {
    $py = Find-Python
    if (-not $py) { throw "python is required to update languages.toml" }
    $cfg = Get-HelixConfigDir
    $queriesDst = Join-Path $cfg "runtime\queries\abyss"
    $queriesSrc = Join-Path $RootDir "helix\runtime\queries\abyss"
    if ($DryRun) {
        Write-Step "Helix" "would update queries and $(Join-Path $cfg 'languages.toml')"
    } else {
        if (Test-Path $queriesDst) { Remove-Item -Recurse -Force $queriesDst }
        New-Item -ItemType Directory -Force -Path $queriesDst | Out-Null
        Copy-Item -Path (Join-Path $queriesSrc "*.scm") -Destination $queriesDst -Force
        & $py (Join-Path $RootDir "scripts\merge_helix_toml.py") (Join-Path $cfg "languages.toml") --snippet (Join-Path $RootDir "helix\languages.toml")
        Write-Step "Helix" "updated queries and $(Join-Path $cfg 'languages.toml')"
    }
    if ((-not $NoGrammarBuild) -and (Get-Command "hx" -ErrorAction SilentlyContinue)) {
        if ($DryRun) {
            Write-Step "Helix" "would run hx --grammar fetch && hx --grammar build"
        } else {
            & hx --grammar fetch *> $null
            if ($LASTEXITCODE -eq 0) {
                & hx --grammar build *> $null
            }
            if ($LASTEXITCODE -eq 0) {
                Write-Step "Helix" "fetched and built abyss grammar"
            } else {
                Write-Warn "Helix" "grammar build failed; run 'hx --grammar fetch && hx --grammar build' manually"
            }
        }
    }
}

function Uninstall-Helix {
    $py = Find-Python
    $cfg = Get-HelixConfigDir
    $queriesDst = Join-Path $cfg "runtime\queries\abyss"
    if ((Test-Path $queriesDst) -and (-not $DryRun)) { Remove-Item -Recurse -Force $queriesDst }
    $toml = Join-Path $cfg "languages.toml"
    if ($py -and (Test-Path $toml) -and (-not $DryRun)) {
        & $py (Join-Path $RootDir "scripts\merge_helix_toml.py") $toml --remove
    }
    Write-Step "Helix" "removed Abyss/Seal config and queries"
}

function Install-Neovim {
    $dst = Join-Path (Get-NvimConfigDir) "pack\abyss\start\abyss-editors"
    if ($DryRun) {
        Write-Step "Neovim" "would install plugin to $dst"
    } else {
        if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
        New-Item -ItemType Directory -Force -Path $dst | Out-Null
        Copy-Item -Path (Join-Path $RootDir "neovim\*") -Destination $dst -Recurse -Force
        Write-Step "Neovim" "installed plugin to $dst"
    }
}

function Uninstall-Neovim {
    $packDir = Join-Path (Get-NvimConfigDir) "pack\abyss"
    if ((Test-Path $packDir) -and (-not $DryRun)) { Remove-Item -Recurse -Force $packDir }
    Write-Step "Neovim" "removed $packDir"
}

function Install-Zed {
    $dst = Join-Path (Get-ZedConfigDir) "extensions\abyss-dev"
    if ($DryRun) {
        Write-Step "Zed" "would stage dev extension at $dst"
    } else {
        if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
        New-Item -ItemType Directory -Force -Path $dst | Out-Null
        Copy-Item -Path (Join-Path $RootDir "zed\*") -Destination $dst -Recurse -Force
        Write-Step "Zed" "staged dev extension at $dst"
        Write-Host "              open Zed -> Extensions -> Install Dev Extension -> select that folder" -ForegroundColor DarkGray
    }
}

function Uninstall-Zed {
    $dst = Join-Path (Get-ZedConfigDir) "extensions\abyss-dev"
    if ((Test-Path $dst) -and (-not $DryRun)) { Remove-Item -Recurse -Force $dst }
    Write-Step "Zed" "removed $dst"
}

if ($Help) { Show-Usage; exit 0 }

$Targets = @()
if ($Editors) {
    foreach ($item in $Editors) {
        $lower = $item.ToLowerInvariant()
        if ($lower -eq "all") {
            $Targets = @("vscode", "helix", "neovim", "zed")
            break
        } elseif ($lower -in @("vscode", "helix", "neovim", "zed")) {
            $Targets += $lower
        } else {
            throw "unknown editor target: $item"
        }
    }
} else {
    if ((Get-VsCodeClis).Count -gt 0 -or (Test-Path (Join-Path $env:USERPROFILE ".vscode\extensions"))) { $Targets += "vscode" }
    if ((Get-Command "hx" -ErrorAction SilentlyContinue) -or (Test-Path (Get-HelixConfigDir))) { $Targets += "helix" }
    if ((Get-Command "nvim" -ErrorAction SilentlyContinue) -or (Test-Path (Get-NvimConfigDir))) { $Targets += "neovim" }
    if ((Get-Command "zed" -ErrorAction SilentlyContinue) -or (Test-Path (Get-ZedConfigDir))) { $Targets += "zed" }
}

$Mode = if ($Uninstall) { "uninstall" } elseif ($DryRun) { "dry-run" } else { "install" }
Write-Header $Mode

if ($Targets.Count -eq 0) {
    Write-Warn "detect" "no supported editors found; pass vscode, helix, neovim, zed, or all"
    exit 0
}

foreach ($target in $Targets) {
    switch ($target) {
        "vscode" { if ($Uninstall) { Uninstall-VsCode } else { Install-VsCode } }
        "helix"  { if ($Uninstall) { Uninstall-Helix }  else { Install-Helix } }
        "neovim" { if ($Uninstall) { Uninstall-Neovim } else { Install-Neovim } }
        "zed"    { if ($Uninstall) { Uninstall-Zed }    else { Install-Zed } }
    }
}

if ((-not $Uninstall) -and (-not (Find-Abyssls))) {
    Write-Warn "abyssls" "not found in PATH or ~/.abyss/bin; syntax highlighting works, install abyss for LSP"
}

if ($Uninstall) {
    Write-Done "Done ($($Targets.Count) editors cleaned)"
} else {
    Write-Done "Done ($($Targets.Count) editors configured)"
}

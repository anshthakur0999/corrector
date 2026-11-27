# One-command setup: installs what is missing, downloads the model, adds the script to Startup, starts it.
# Safe to run again. Keep this file ASCII-only: Windows PowerShell 5.1 misreads other characters.
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

function Install-Pkg($id) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw "winget was not found. Install 'App Installer' from the Microsoft Store, then run setup again."
    }
    Write-Host "Installing $id (a Windows permission prompt may appear)..."
    winget install --id $id -e --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { throw "winget could not install $id (exit code $LASTEXITCODE)." }
    # a fresh install is not on this session's PATH yet
    $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
}

function Find-Python {
    # skip the Microsoft Store stub in WindowsApps: it opens the Store instead of running Python
    $c = Get-Command python -ErrorAction SilentlyContinue | Where-Object { $_.Source -notlike "*\WindowsApps\*" } | Select-Object -First 1
    if ($c) { return $c.Source }
    if (Get-Command py -ErrorAction SilentlyContinue) {
        $p = & py -3 -c "import sys; print(sys.executable)"
        if ($LASTEXITCODE -eq 0 -and $p) { return $p }
    }
    $f = Get-ChildItem "$env:LOCALAPPDATA\Programs\Python\Python3*\python.exe" -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
    if ($f) { return $f.FullName }
}

function Find-Ahk {  # must be AutoHotkey v2; a v1 install does not count
    foreach ($d in "$env:ProgramFiles\AutoHotkey\v2", "$env:LOCALAPPDATA\Programs\AutoHotkey\v2") {
        $e = Join-Path $d "AutoHotkey64.exe"
        if (Test-Path $e) { return $e }
    }
}

function Find-Ollama {
    $c = Get-Command ollama -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    $p = "$env:LOCALAPPDATA\Programs\Ollama\ollama.exe"
    if (Test-Path $p) { return $p }
}

function Test-Api {
    # 127.0.0.1, not localhost: "localhost" can resolve to IPv6, where Ollama does not listen, and time out
    try { $null = Invoke-RestMethod http://127.0.0.1:11434/api/version -TimeoutSec 2; $true } catch { $false }
}

$py = Find-Python;     if (-not $py)     { Install-Pkg "Python.Python.3.12";   $py = Find-Python }
$ahk = Find-Ahk;       if (-not $ahk)    { Install-Pkg "AutoHotkey.AutoHotkey"; $ahk = Find-Ahk }
$ollama = Find-Ollama; if (-not $ollama) { Install-Pkg "Ollama.Ollama";         $ollama = Find-Ollama }
if (-not $py)     { throw "Python 3 was installed but could not be found. Open a new terminal and run setup again." }
if (-not $ahk)    { throw "AutoHotkey v2 was installed but could not be found. Open a new terminal and run setup again." }
if (-not $ollama) { throw "Ollama was installed but could not be found. Open a new terminal and run setup again." }

& $py corrector.py --selftest
if ($LASTEXITCODE -ne 0) { throw "corrector.py self-check failed." }

# the Ollama server must be running before a model can be downloaded
if (-not (Test-Api)) {
    for ($i = 0; $i -lt 20 -and -not (Test-Api); $i++) { Start-Sleep 1 }
}
if (-not (Test-Api)) {
    Start-Process (Join-Path (Split-Path $ollama) "ollama app.exe")
    for ($i = 0; $i -lt 60 -and -not (Test-Api); $i++) { Start-Sleep 1 }
}
if (-not (Test-Api)) { throw "Ollama is not responding on port 11434. Start Ollama from the Start menu and run setup again." }

$model = [regex]::Match((Get-Content corrector.py -Raw), 'MODEL = "([^"]+)"').Groups[1].Value
if (-not $model) { throw "Could not read MODEL from corrector.py." }
Write-Host "Downloading model $model (about 2.5 GB, first run only)..."
& $ollama pull $model
if ($LASTEXITCODE -ne 0) { throw "Could not download model $model." }

# always rewrite the shortcut so it points at this copy of the folder
$lnk = Join-Path ([Environment]::GetFolderPath("Startup")) "Corrector.lnk"
$s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
$s.TargetPath = $ahk
$s.Arguments = "`"$PSScriptRoot\corrector.ahk`" `"$py`""
$s.WorkingDirectory = $PSScriptRoot
$s.Save()
Start-Process $ahk -ArgumentList $s.Arguments

Write-Host ""
Write-Host "Done. Select text in any app and press Win+Alt+J."

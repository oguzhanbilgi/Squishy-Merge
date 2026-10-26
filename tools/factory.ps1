<#
Squishy Merge — one-command release factory (Windows PowerShell 5.1+). Wraps the existing release tooling; every build
runs from an isolated copy under build/factory/ and never writes the checkout, the owner's saves or protected packages.

  powershell -ExecutionPolicy Bypass -File tools/factory.ps1 <command> [options]

  preview              debug QA APK (qa065, TEST ads) -> A36 update in place (data kept), launch, 5 tabs, shots + log
      -NoDevice        build only
      -Rebuild         build even if the shipped game files are unchanged
  store                Google Play assets from the real game: 8 EN + 8 TR 1080x1920 screenshots (V3 UI), 512 icon,
                       1024x500 feature graphic, listing texts with Play limit checks, gallery.html
      -Only <list>     re-run only some shot sets (e.g. home,map)
  rc                   release candidate: focused tests for what changed since the RC1 evidence, release gate,
                       AAB if the upload key env vars exist (otherwise the table of missing inputs). Billing stays OFF.
      -FullGate        run the full suite gate instead of the focused set
  play-sync            Google Play Developer API: readiness + listing/graphics/SKU/track/tester diff. DRY-RUN by default.
      -Apply           write listings + graphics (asks for typed confirmation; never AAB / rollout / product activation)
  status               one short table of the release state
  upload-key           create the Play upload keystore OUTSIDE the repo (%USERPROFILE%\.squishy\upload-keystore.jks);
                       you type the password, it is never stored or printed. rc then asks for it to sign the AAB.
#>
param(
    [Parameter(Position = 0)][ValidateSet('preview', 'store', 'rc', 'play-sync', 'status', 'upload-key', 'help')][string]$Command = 'help',
    [switch]$NoDevice,
    [switch]$Rebuild,
    [string]$Only = '',
    [switch]$FullGate,
    [switch]$Apply
)
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Factory = Join-Path $PSScriptRoot 'factory'

function Find-Bash {
    foreach ($p in @("$env:ProgramFiles\Git\bin\bash.exe", "${env:ProgramFiles(x86)}\Git\bin\bash.exe", "$env:LOCALAPPDATA\Programs\Git\bin\bash.exe")) {
        if ($p -and (Test-Path $p)) { return $p }
    }
    $c = Get-Command bash.exe -ErrorAction SilentlyContinue
    if ($c -and $c.Source -notmatch 'System32') { return $c.Source }
    throw 'Git Bash not found (install Git for Windows).'
}

function Invoke-Bash([string]$Script, [string[]]$ScriptArgs) {
    $bash = Find-Bash
    $env:MSYS_NO_PATHCONV = '1'
    & $bash (Join-Path $Factory $Script) @ScriptArgs | Out-Host   # show output; the function returns only the exit code
    return $LASTEXITCODE
}

$KeyDir = Join-Path $env:USERPROFILE '.squishy'
$Keystore = Join-Path $KeyDir 'upload-keystore.jks'

function Find-Keytool {
    if ($env:JAVA_HOME -and (Test-Path "$env:JAVA_HOME\bin\keytool.exe")) { return "$env:JAVA_HOME\bin\keytool.exe" }
    $c = Get-Command keytool.exe -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    throw 'keytool not found (install a JDK, e.g. the one the Godot Android export uses).'
}

function Read-Secret([string]$Prompt) {
    $s = Read-Host $Prompt -AsSecureString
    $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b) }
}

function Invoke-Py([string]$Script, [string[]]$ScriptArgs) {
    & python -X utf8 (Join-Path $Factory $Script) @ScriptArgs | Out-Host
    return $LASTEXITCODE
}

Push-Location $Root
try {
    switch ($Command) {
        'preview' { $a = @(); if ($NoDevice) { $a += '--no-device' }; if ($Rebuild) { $a += '--rebuild' }; $code = Invoke-Bash 'preview.sh' $a }
        'store' { $a = @(); if ($Only) { $a += "--only=$Only" }; $code = Invoke-Bash 'store.sh' $a }
        'rc' {
            $a = @(); if ($FullGate) { $a += '--full' }
            $set = $false
            if (-not $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH -and (Test-Path $Keystore)) {
                $pw = Read-Secret 'Upload key password (Enter = skip signing, gate check only)'
                if ($pw) {
                    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $Keystore; $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = 'upload'
                    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $pw; $set = $true
                }
                $pw = $null
            }
            try { $code = Invoke-Bash 'rc.sh' $a }
            finally {
                if ($set) { Remove-Item Env:\GODOT_ANDROID_KEYSTORE_RELEASE_PATH, Env:\GODOT_ANDROID_KEYSTORE_RELEASE_USER, Env:\GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -ErrorAction SilentlyContinue }
            }
        }
        'play-sync' {
            $a = @('--root', $Root)
            if ($Apply) {
                Write-Host 'play-sync -Apply writes the store listing and graphics to Google Play Console (no AAB, no rollout, no product activation).'
                $answer = Read-Host 'Type APPLY to continue'
                if ($answer -ne 'APPLY') { Write-Host 'Cancelled — nothing was written.'; $code = 1; break }
                $a += '--apply'
            }
            $code = Invoke-Py 'play_sync.py' $a
        }
        'status' { $code = Invoke-Py 'status.py' @('--root', $Root) }
        'upload-key' {
            if (Test-Path $Keystore) { Write-Host "Upload keystore already exists: $Keystore (not touched)."; $code = 0; break }
            if ($Keystore.StartsWith($Root, [StringComparison]::OrdinalIgnoreCase)) { throw 'keystore path is inside the repo' }
            $kt = Find-Keytool
            $p1 = Read-Secret 'Choose the upload key password (at least 12 characters)'
            $p2 = Read-Secret 'Type it again'
            if ($p1 -ne $p2 -or $p1.Length -lt 12) { Write-Host 'Passwords differ or are shorter than 12 characters - nothing created.'; $code = 1; break }
            New-Item -ItemType Directory -Force $KeyDir | Out-Null
            $env:SQUISHY_UPLOAD_KS_PASS = $p1
            # keytool prints its progress on stderr; Windows PowerShell 5.1 turns that into an error record, which the
            # script-wide 'Stop' would make fatal mid-generation -> run keytool with 'Continue' and judge by the exit code
            $eap = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
            try {
                & $kt -genkeypair -keystore $Keystore -storetype PKCS12 -alias upload -keyalg RSA -keysize 4096 -validity 10000 `
                    -dname 'CN=ObAppStudio Upload Key, O=ObAppStudio' -storepass:env SQUISHY_UPLOAD_KS_PASS -keypass:env SQUISHY_UPLOAD_KS_PASS -noprompt 2>$null | Out-Null
                $ktExit = $LASTEXITCODE
                $fp = & $kt -list -v -keystore $Keystore -alias upload -storepass:env SQUISHY_UPLOAD_KS_PASS 2>$null | Select-String 'SHA256:'
            } finally {
                $ErrorActionPreference = $eap
                Remove-Item Env:\SQUISHY_UPLOAD_KS_PASS -ErrorAction SilentlyContinue; $p1 = $null; $p2 = $null
            }
            if ($ktExit -ne 0) { Write-Host "keytool failed (exit $ktExit) - nothing usable created."; $code = 1; break }
            if (-not (Test-Path $Keystore)) { Write-Host 'keytool did not create the keystore.'; $code = 1; break }
            Write-Host "Created: $Keystore (alias 'upload', RSA 4096, PKCS12)"
            Write-Host "Upload certificate $($fp.Line.Trim())"
            Write-Host 'BACK IT UP NOW: copy this file to a USB stick or your password manager and keep the password with it.'
            Write-Host 'If it is ever lost, Play App Signing lets you request an upload-key reset from Google support.'
            $code = 0
        }
        default { Get-Help $PSCommandPath -Full | Out-Null; (Get-Content $PSCommandPath -TotalCount 20) -join "`n" | Write-Host; $code = 0 }
    }
}
finally { Pop-Location }
exit $code

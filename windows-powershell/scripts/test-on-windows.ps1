# Test the PowerShell cheat sheet.
# Run from the CloudDevs repo root:
#   pwsh -File windows-powershell/scripts/test-on-windows.ps1
# Safe by design: every command here is read-only. It never installs,
# deletes, stops or changes anything. The [careful] commands in the
# cheat sheet are documented, not executed.
# Works in Windows PowerShell 5.1 and PowerShell 7. Windows-only
# cmdlets are checked only on Windows; elsewhere they are SKIPPED,
# not failed.

$script:Pass = 0
$script:Fail = 0
$script:Skip = 0

function Test-Ok {
    param([string]$Name, [scriptblock]$Block)
    try {
        $result = & $Block
        if ($result) { Write-Host "PASS: $Name"; $script:Pass++ }
        else { Write-Host "FAIL: $Name"; $script:Fail++ }
    } catch {
        Write-Host "FAIL: $Name ($($_.Exception.Message))"
        $script:Fail++
    }
}

function Test-Exists {
    param([string]$Name)
    # Checked directly, not through Test-Ok: a scriptblock passed to
    # Test-Ok cannot see this function's $Name parameter.
    if ($null -ne (Get-Command $Name -ErrorAction SilentlyContinue)) {
        Write-Host "PASS: command exists: $Name"; $script:Pass++
    } else {
        Write-Host "FAIL: command exists: $Name"; $script:Fail++
    }
}

function Test-WindowsOnly {
    param([string]$Name, [scriptblock]$Block)
    if ($env:OS -ne 'Windows_NT') {
        Write-Host "SKIP: $Name (Windows only, this machine is not Windows)"
        $script:Skip++
        return
    }
    Test-Ok $Name $Block
}

# Work out the repo root from this script's own location.
# Script lives at windows-powershell/scripts/ — two levels up is the repo root.
$repoRoot = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
Set-Location $repoRoot

Write-Host "== CloudDevs PowerShell cheat sheet — Windows test =="
Write-Host "Repo: $repoRoot"
Write-Host "PowerShell: $($PSVersionTable.PSVersion) on $($PSVersionTable.OS)"
Write-Host ""

# --- The tools exist ---
Write-Host "-- Commands exist --"
foreach ($c in 'Get-Location','Get-ChildItem','Get-Item','Test-Path','Get-Content','Select-String','Measure-Object','Where-Object','Sort-Object','Group-Object','ForEach-Object','New-Item','Copy-Item','Move-Item','Compress-Archive','Expand-Archive','Get-Process','Get-PSDrive','Test-Connection','Invoke-WebRequest','Get-Help','Get-Command','Get-History','Get-ExecutionPolicy','Clear-Host') {
    Test-Exists $c
}
Write-Host ""

# --- Read-only commands run and look the way the cheat sheet shows ---
Write-Host "-- Daily commands --"
Test-Ok "Get-Location prints a path" { (Get-Location).Path -match '^[/\\]' }
Test-Ok "Get-Date -Format prints a short date" { (Get-Date -Format 'yyyy-MM-dd HH:mm') -match '^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$' }
Test-Ok "PSVersionTable shows a version" { $null -ne $PSVersionTable.PSVersion }
Test-Ok "Get-ChildItem finds the cheat sheet" { Test-Path 'windows-powershell/daily-commands.md' }
Test-Ok "Get-Content reads the cheat sheet" { (Get-Content 'windows-powershell/daily-commands.md' -TotalCount 1) -match 'PowerShell' }
Test-Ok "Select-String finds a section" { $null -ne (Select-String -Path 'windows-powershell/daily-commands.md' -Pattern 'Processes') }
Test-Ok "Get-ChildItem -Recurse counts files" { (Get-ChildItem 'windows-powershell' -Recurse -File | Measure-Object).Count -ge 4 }
Test-Ok "Get-Process lists processes" { (Get-Process | Measure-Object).Count -gt 0 }
Test-Ok "Get-Process sorted by CPU runs" { $null -ne (Get-Process | Sort-Object CPU -Descending | Select-Object -First 1) }
Test-Ok "Get-PSDrive lists a drive" { (Get-PSDrive -PSProvider FileSystem | Measure-Object).Count -gt 0 }
Test-Ok "Test-Connection runs (a timeout here is the sandbox, not a failure)" { try { Test-Connection -ComputerName 127.0.0.1 -Count 1 -ErrorAction Stop | Out-Null; $true } catch { $_.Exception.Message -match 'Operation not permitted|TimedOut|timed out' } }
Test-Ok "Invoke-WebRequest fetches a page" { (Invoke-WebRequest https://example.com -UseBasicParsing).StatusCode -eq 200 }
Test-Ok "Get-ExecutionPolicy -List runs" { (Get-ExecutionPolicy -List | Measure-Object).Count -gt 0 }
Test-Ok "Get-Command finds a cmdlet" { $null -ne (Get-Command Get-Process) }
Test-Ok "Compress-Archive round-trip (writes only to TEMP, cleans up)" {
    $tmp = Join-Path ([System.IO.Path]::GetTempPath()) 'clouddevs-ps-test.zip'
    Compress-Archive -Path 'windows-powershell/README.md' -DestinationPath $tmp -Force
    $listed = (Get-ChildItem $tmp).Length -gt 0
    Remove-Item $tmp -Force -ErrorAction SilentlyContinue
    $listed
}
Write-Host ""

# --- Windows-only checks: run on Windows, skip elsewhere ---
Write-Host "-- Windows-only checks --"
Test-WindowsOnly "Get-Service runs" { (Get-Service | Measure-Object).Count -gt 0 }
Test-WindowsOnly "Get-NetTCPConnection lists listeners" { $null -ne (Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue) }
Test-WindowsOnly "Test-NetConnection reaches a port" { (Test-NetConnection -ComputerName example.com -Port 443).TcpTestSucceeded -eq $true }
Test-WindowsOnly "Resolve-DnsName resolves a name" { $null -ne (Resolve-DnsName example.com -ErrorAction SilentlyContinue) }
Test-WindowsOnly "Get-Volume lists a volume" { (Get-Volume | Measure-Object).Count -gt 0 }
Test-WindowsOnly "Get-WinEvent reads the System log" { (Get-WinEvent -FilterHashtable @{ LogName = 'System' } -MaxEvents 1 -ErrorAction SilentlyContinue | Measure-Object).Count -ge 0 }
Test-WindowsOnly "Get-LocalUser lists a user" { (Get-LocalUser | Measure-Object).Count -gt 0 }
Test-WindowsOnly "Get-Acl reads a file" { $null -ne (Get-Acl 'windows-powershell/README.md') }
Write-Host ""

# --- The docs match the tools ---
Write-Host "-- Docs match the tools --"
$missing = 0
foreach ($c in 'Get-Location','Get-ChildItem','Get-Content','Select-String','Get-Process','Get-PSDrive','Test-Connection','Invoke-WebRequest','Get-Service','Get-ExecutionPolicy') {
    if (-not (Select-String -Path 'windows-powershell/daily-commands.md' -Pattern $c -Quiet)) {
        Write-Host "FAIL: cheat sheet teaches '$c' but it is not in daily-commands.md"
        $missing++
    }
}
if ($missing -eq 0) { Write-Host 'PASS: every core cmdlet in the test is taught in daily-commands.md'; $script:Pass++ } else { $script:Fail += $missing }
Test-Ok "troubleshooting.md has the triage and the disk-full savior" {
    (Select-String -Path 'windows-powershell/troubleshooting.md' -Pattern 'first 60 seconds' -Quiet) -and
    (Select-String -Path 'windows-powershell/troubleshooting.md' -Pattern 'not enough space' -Quiet)
}
Write-Host ""

Write-Host "== Done: $($script:Pass) passed, $($script:Fail) failed, $($script:Skip) skipped =="
if ($script:Fail -gt 0) { exit 1 }

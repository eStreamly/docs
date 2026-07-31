<#
.SYNOPSIS
  Validate merchant onboarding infra readiness (ESTREAMLY-2575).

.DESCRIPTION
  Checks that the shortname host (and optional custom host) appear in git ingress
  YAML, DNS resolves, and HTTP returns success. Does not require cluster kubectl.

.PARAMETER Shortname
  Business shortname.

.PARAMETER Env
  qa or prod.

.PARAMETER CustomHost
  Optional custom domain to probe.

.PARAMETER EksRoot
  Path to estreamly-aws-eks checkout. Default: sibling of tools under workspace.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string] $Shortname,

    [Parameter(Mandatory = $true)]
    [ValidateSet('qa', 'prod')]
    [string] $Env,

    [string] $CustomHost,

    [string] $EksRoot
)

$ErrorActionPreference = 'Continue'
$short = $Shortname.ToLowerInvariant()
$script:failed = 0

if (-not $EksRoot) {
    $EksRoot = Join-Path (Split-Path $PSScriptRoot -Parent) 'estreamly-aws-eks'
}

$baseDomain = if ($Env -eq 'qa') { 'estreamlyqa.com' } else { 'estreamly.com' }
$upstream = "$short.$baseDomain"
$ingressRel = if ($Env -eq 'qa') {
    'src/namespace/estreamly-app-dev/ingress/1-nginx-ingress.yml'
} else {
    'src/namespace/estreamly-app/ingress/1-nginx-ingress.yml'
}
$ingressPath = Join-Path $EksRoot $ingressRel

function Write-Check {
    param(
        [bool] $Ok,
        [string] $Name,
        [string] $Detail
    )
    if ($Ok) {
        Write-Host ("[PASS] {0} - {1}" -f $Name, $Detail) -ForegroundColor Green
    }
    else {
        Write-Host ("[FAIL] {0} - {1}" -f $Name, $Detail) -ForegroundColor Red
        $script:failed++
    }
}

Write-Host ("Validating {0} ({1})" -f $short, $Env)
Write-Host ("EksRoot: {0}" -f $EksRoot)

if (Test-Path $ingressPath) {
    $content = Get-Content -Raw $ingressPath
    $pattern = [regex]::Escape("host: $upstream")
    Write-Check -Ok ($content -match $pattern) -Name 'shortname-in-git' -Detail ("{0} in {1}" -f $upstream, $ingressRel)
}
else {
    Write-Check -Ok $false -Name 'shortname-in-git' -Detail ("Missing file {0}" -f $ingressPath)
}

if ($CustomHost) {
    $ingressDir = Split-Path $ingressPath -Parent
    $found = $false
    Get-ChildItem -Path $ingressDir -Filter '*.yml' -ErrorAction SilentlyContinue | ForEach-Object {
        if ((Get-Content -Raw $_.FullName) -match [regex]::Escape("host: $CustomHost")) {
            $found = $true
        }
    }
    Write-Check -Ok $found -Name 'custom-host-in-git' -Detail ("{0} under {1}" -f $CustomHost, $ingressDir)
}

function Test-DnsAndHttp {
    param([string] $HostName)

    $dnsOk = $false
    try {
        $null = [System.Net.Dns]::GetHostAddresses($HostName)
        $dnsOk = $true
    }
    catch {
        $dnsOk = $false
    }
    Write-Check -Ok $dnsOk -Name 'dns' -Detail $HostName

    $url = "https://$HostName/"
    try {
        $resp = Invoke-WebRequest -Uri $url -Method Head -MaximumRedirection 5 -TimeoutSec 20 -UseBasicParsing -ErrorAction Stop
        Write-Check -Ok ($resp.StatusCode -ge 200 -and $resp.StatusCode -lt 400) -Name 'http' -Detail ("{0} -> {1}" -f $url, $resp.StatusCode)
    }
    catch {
        try {
            $resp = Invoke-WebRequest -Uri $url -Method Get -MaximumRedirection 5 -TimeoutSec 20 -UseBasicParsing -ErrorAction Stop
            Write-Check -Ok ($resp.StatusCode -ge 200 -and $resp.StatusCode -lt 400) -Name 'http' -Detail ("{0} -> {1}" -f $url, $resp.StatusCode)
        }
        catch {
            Write-Check -Ok $false -Name 'http' -Detail ("{0} - {1}" -f $url, $_.Exception.Message)
        }
    }
}

Test-DnsAndHttp -HostName $upstream
if ($CustomHost) {
    Test-DnsAndHttp -HostName $CustomHost
}

if ($script:failed -gt 0) {
    Write-Host ""
    Write-Host ("{0} check(s) failed." -f $script:failed) -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "All checks passed." -ForegroundColor Green
exit 0

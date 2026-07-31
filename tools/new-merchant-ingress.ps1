<#
.SYNOPSIS
  Generate merchant ingress YAML snippets for QA or prod (ESTREAMLY-2575).

.DESCRIPTION
  Emits a shortname host rule and optionally a custom-domain Ingress manifest.
  Does not apply to the cluster — open a PR in estreamly-aws-eks.

.PARAMETER Shortname
  Business shortname (hostname first label).

.PARAMETER Env
  qa or prod.

.PARAMETER CustomHost
  Optional custom domain (e.g. live.banditosinc.com).

.PARAMETER OutDir
  Directory for generated files. Default: ./out-ingress-{shortname}

.PARAMETER WhatIf
  Print paths and summary without writing files.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9_.-]*$')]
    [string] $Shortname,

    [Parameter(Mandatory = $true)]
    [ValidateSet('qa', 'prod')]
    [string] $Env,

    [string] $CustomHost,

    [string] $OutDir
)

$ErrorActionPreference = 'Stop'
$short = $Shortname.ToLowerInvariant()

$baseDomain = if ($Env -eq 'qa') { 'estreamlyqa.com' } else { 'estreamly.com' }
$namespace = if ($Env -eq 'qa') { 'estreamly-app-dev' } else { 'estreamly-app' }
$upstream = "$short.$baseDomain"

if (-not $OutDir) {
    $OutDir = Join-Path (Get-Location) "out-ingress-$short-$Env"
}

$snippet = @"
    - host: $upstream
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: portal
                port:
                  number: 80
"@

$customYaml = $null
if ($CustomHost) {
    $ingressName = "ingress-nginx-$short-estreamly-app"
    $customYaml = @"
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: $ingressName
  namespace: $namespace
  annotations:
    nginx.ingress.kubernetes.io/ssl-redirect: "false"
    nginx.ingress.kubernetes.io/force-ssl-redirect: "false"
    nginx.ingress.kubernetes.io/rewrite-target: /
    nginx.ingress.kubernetes.io/upstream-vhost: $upstream
spec:
  ingressClassName: nginx
  defaultBackend:
    service:
      name: portal
      port:
        number: 80
  rules:
    - host: $CustomHost
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: portal
                port:
                  number: 80
"@
}

$targetIngress = if ($Env -eq 'qa') {
    'estreamly-aws-eks/src/namespace/estreamly-app-dev/ingress/1-nginx-ingress.yml'
} else {
    'estreamly-aws-eks/src/namespace/estreamly-app/ingress/1-nginx-ingress.yml'
}

Write-Host "Shortname:  $short"
Write-Host "Env:        $Env"
Write-Host "Upstream:   $upstream"
Write-Host "Paste into: $targetIngress"
if ($CustomHost) { Write-Host "Custom:     $CustomHost → upstream-vhost $upstream" }

if ($WhatIfPreference) {
    Write-Host "`n[WhatIf] Would write to $OutDir"
    Write-Host $snippet
    if ($customYaml) { Write-Host $customYaml }
    return
}

if ($PSCmdlet.ShouldProcess($OutDir, 'Write generated ingress files')) {
    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
    $snippetPath = Join-Path $OutDir 'shortname-host-snippet.yml'
    Set-Content -Path $snippetPath -Value $snippet -Encoding utf8
    Write-Host "Wrote $snippetPath"

    if ($customYaml) {
        $customPath = Join-Path $OutDir "nginx-$short-custom-ingress.yml"
        Set-Content -Path $customPath -Value $customYaml -Encoding utf8
        Write-Host "Wrote $customPath"
    }

    $readme = @"
# Generated ingress for $short ($Env)

1. Paste ``shortname-host-snippet.yml`` into ``$targetIngress`` rules list.
2. If present, copy ``nginx-$short-custom-ingress.yml`` into the env ingress folder and open a PR.
3. After sync: ``.\tools\validate-merchant-onboarding.ps1 -Shortname $short -Env $Env``
"@
    Set-Content -Path (Join-Path $OutDir 'README.md') -Value $readme -Encoding utf8
}

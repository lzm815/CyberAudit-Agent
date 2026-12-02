[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$Target,
    [string]$Output = "",
    [switch]$SkipSemgrep,
    [switch]$SkipGitleaks,
    [switch]$SkipTrivy,
    [switch]$SkipDependencyChecks
)

$ErrorActionPreference = "Continue"
$targetPath = (Resolve-Path -LiteralPath $Target -ErrorAction Stop).Path
$repoRoot = Split-Path -Parent $PSScriptRoot
if (-not $Output) { $Output = Join-Path $repoRoot "reports" }
if (-not [IO.Path]::IsPathRooted($Output)) { $Output = Join-Path (Get-Location).Path $Output }
New-Item -ItemType Directory -Force -Path $Output | Out-Null

$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$findings = [System.Collections.Generic.List[object]]::new()
$scannerRuns = [System.Collections.Generic.List[object]]::new()

function Add-Run {
    param([string]$Name,[string]$Status,[int]$ExitCode,[string]$Summary)
    $script:scannerRuns.Add([pscustomobject]@{
        name=$Name; status=$Status; exit_code=$ExitCode; summary=$Summary
    })
}
function Run-External {
    param([string]$Name,[string]$Exe,[string[]]$Args)
    $cmd = Get-Command $Exe -ErrorAction SilentlyContinue
    if (-not $cmd) { Add-Run $Name "SKIPPED" -1 "$Exe not installed"; return }
    Push-Location $targetPath
    try {
        $outputLines = & $Exe @Args 2>&1
        $code = $LASTEXITCODE
        $summary = (($outputLines | Select-Object -First 12) -join "`n")
        $status = if ($code -eq 0) { "COMPLETED" } else { "COMPLETED_WITH_FINDINGS_OR_ERRORS" }
        Add-Run $Name $status $code $summary
        if ($code -ne 0) {
            $script:findings.Add([pscustomobject]@{
                id=("$Name-" + [guid]::NewGuid().ToString("N").Substring(0,8))
                scanner=$Name; severity="REVIEW"; title="$Name returned exit code $code"
                file=""; line=$null; evidence=$summary
                impact="Scanner returned a non-zero exit code; inspect output to distinguish findings from execution errors."
                remediation="Review scanner output and validate findings manually."
                confidence="LOW"
            })
        }
    } catch {
        Add-Run $Name "ERROR" -1 $_.Exception.Message
    } finally { Pop-Location }
}

$hasDotnet = @(Get-ChildItem $targetPath -Recurse -File -Include *.sln,*.csproj -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\(bin|obj|node_modules)\\' }).Count -gt 0
$hasNode = Test-Path (Join-Path $targetPath "package.json")
$hasDocker = (Test-Path (Join-Path $targetPath "Dockerfile")) -or (Test-Path (Join-Path $targetPath "docker-compose.yml")) -or (Test-Path (Join-Path $targetPath "compose.yaml"))

if (-not $SkipSemgrep) { Run-External "semgrep" "semgrep" @("scan","--config","auto","--json","--quiet") }
if (-not $SkipGitleaks) { Run-External "gitleaks" "gitleaks" @("detect","--source",$targetPath,"--no-git","--redact","--report-format","json","--report-path",(Join-Path $Output "gitleaks-$stamp.json")) }
if (-not $SkipTrivy) { Run-External "trivy" "trivy" @("fs","--scanners","vuln,misconfig,secret","--format","json",$targetPath) }

if (-not $SkipDependencyChecks -and $hasDotnet) {
    $projects = Get-ChildItem $targetPath -Recurse -File -Include *.csproj -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\(bin|obj|node_modules)\\' }
    if ($projects.Count -gt 0) {
        foreach ($p in $projects) {
            Push-Location $p.DirectoryName
            try {
                $out = dotnet list $p.Name package --vulnerable --include-transitive 2>&1
                $code = $LASTEXITCODE
                Add-Run "dotnet-vulnerable-packages" $(if ($code -eq 0) {"COMPLETED"} else {"ERROR"}) $code (($out | Select-Object -First 20) -join "`n")
                if (($out -join "`n") -match "has the following vulnerable packages|Vulnerability") {
                    $findings.Add([pscustomobject]@{id="dotnet-package-$([guid]::NewGuid().ToString('N').Substring(0,8))";scanner="dotnet";severity="REVIEW";title="Potential vulnerable NuGet dependency";file=$p.FullName.Substring($targetPath.Length).TrimStart('\');line=$null;evidence=(($out | Select-Object -First 20) -join "`n");impact="A dependency may contain a known vulnerability.";remediation="Upgrade to a fixed compatible version and run tests.";confidence="MEDIUM"})
                }
            } finally { Pop-Location }
        }
    }
}
if (-not $SkipDependencyChecks -and $hasNode) {
    if (Get-Command npm -ErrorAction SilentlyContinue) {
        Push-Location $targetPath
        try {
            $out = npm audit --json 2>&1
            $code = $LASTEXITCODE
            $auditPath = Join-Path $Output "npm-audit-$stamp.json"
            ($out -join "`n") | Set-Content -Encoding utf8 $auditPath
            Add-Run "npm-audit" $(if ($code -eq 0) {"COMPLETED"} else {"COMPLETED_WITH_FINDINGS_OR_ERRORS"}) $code "Raw JSON saved to $auditPath"
            if ($code -ne 0) {
                $findings.Add([pscustomobject]@{id="npm-audit-review";scanner="npm";severity="REVIEW";title="npm audit reported issues or failed";file="package-lock.json";line=$null;evidence="See npm audit JSON output.";impact="A direct or transitive package may have a known advisory.";remediation="Review advisory, upgrade compatible packages, and run tests.";confidence="MEDIUM"})
            }
        } finally { Pop-Location }
    } else { Add-Run "npm-audit" "SKIPPED" -1 "npm not installed" }
}

$report = [pscustomobject]@{
    schema_version="1.0"; project=[IO.Path]::GetFileName($targetPath)
    target=$targetPath; generated_at=(Get-Date).ToString("o")
    policy="read-only; no exploit execution; no source upload"
    scanners=$scannerRuns; findings=$findings
    summary=[pscustomobject]@{
        scanner_count=$scannerRuns.Count; finding_count=$findings.Count
        skipped_count=@($scannerRuns | Where-Object status -eq "SKIPPED").Count
        error_count=@($scannerRuns | Where-Object status -eq "ERROR").Count
    }
}
$jsonPath = Join-Path $Output "audit-$stamp.json"
$mdPath = Join-Path $Output "audit-$stamp.md"
$report | ConvertTo-Json -Depth 12 | Set-Content -Encoding utf8 $jsonPath
$md = @("# Security Audit Report","","- Project: $($report.project)","- Generated: $($report.generated_at)","- Mode: read-only","- Scanners: $($report.summary.scanner_count)","- Findings: $($report.summary.finding_count)","- Skipped: $($report.summary.skipped_count)","- Errors: $($report.summary.error_count)","","## Scanner status")
foreach ($r in $scannerRuns) { $md += "- **$($r.name)** — $($r.status) (exit $($r.exit_code))" }
$md += @("","## Findings")
if ($findings.Count -eq 0) { $md += "No findings were emitted by the wrapper. This does not prove the project is secure." }
foreach ($f in $findings) { $md += @("","### [$($f.severity)] $($f.title)","- Scanner: $($f.scanner)","- File: $($f.file)","- Confidence: $($f.confidence)","- Evidence: $($f.evidence)","- Impact: $($f.impact)","- Remediation: $($f.remediation)") }
$md += @("","## Limitations","","This report is an automated triage artifact. Review scanner output, validate findings, and perform human security review before release.")
$md | Set-Content -Encoding utf8 $mdPath
Write-Host "Audit completed."
Write-Host "JSON: $jsonPath"
Write-Host "Markdown: $mdPath"

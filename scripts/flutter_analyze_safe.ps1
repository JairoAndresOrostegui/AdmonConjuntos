param(
  [string]$Target = ".",
  [int]$TimeoutSec = 120,
  [switch]$NoPub,
  [switch]$SkipGlobalCleanup
)

$ErrorActionPreference = "Stop"

& "$PSScriptRoot\flutter_cleanup.ps1" -SkipGlobalCleanup:$SkipGlobalCleanup

$workspace = (Resolve-Path $PSScriptRoot\..).Path
$args = @("analyze")
if ($NoPub) {
  $args += "--no-pub"
}
$args += $Target

Write-Host "Running: flutter $($args -join ' ')"
$job = Start-Job -ScriptBlock {
  param($JobWorkspace, $JobArgs)
  Set-Location $JobWorkspace
  & "C:\flutter\bin\flutter.bat" @JobArgs
  [pscustomobject]@{
    ExitCode = $LASTEXITCODE
  }
} -ArgumentList $workspace, $args

if (-not (Wait-Job -Job $job -Timeout $TimeoutSec)) {
  Write-Warning "flutter analyze exceeded ${TimeoutSec}s. Stopping analyzer processes."
  & "$PSScriptRoot\flutter_cleanup.ps1" -SkipGlobalCleanup:$SkipGlobalCleanup
  Stop-Job -Job $job -ErrorAction SilentlyContinue
  Remove-Job -Job $job -Force -ErrorAction SilentlyContinue
  exit 124
}

$result = Receive-Job -Job $job
$exitCode = 0
if ($result -and $null -ne $result.ExitCode) {
  $exitCode = [int]$result.ExitCode
}
Remove-Job -Job $job -Force -ErrorAction SilentlyContinue
exit $exitCode

param(
  [switch]$SkipGlobalCleanup
)

$ErrorActionPreference = "Stop"

function Remove-PathIfExists {
  param(
    [Parameter(Mandatory = $true)]
    [string]$LiteralPath
  )

  if (Test-Path -LiteralPath $LiteralPath) {
    Remove-Item -LiteralPath $LiteralPath -Recurse -Force -ErrorAction SilentlyContinue
  }
}

function Stop-FlutterProcesses {
  $names = @("dart", "dartvm", "dartaotruntime", "java", "gradle")
  Get-Process -ErrorAction SilentlyContinue |
    Where-Object { $names -contains $_.ProcessName } |
    Stop-Process -Force -ErrorAction SilentlyContinue
}

$workspace = (Resolve-Path $PSScriptRoot\..).Path

Write-Host "Cleaning Flutter/Dart state in $workspace"
Stop-FlutterProcesses
Remove-PathIfExists -LiteralPath (Join-Path $workspace ".dart_tool\chrome-device")
Remove-PathIfExists -LiteralPath (Join-Path $workspace "build")

if (-not $SkipGlobalCleanup) {
  Remove-PathIfExists -LiteralPath "C:\flutter\bin\cache\lockfile"
  Remove-PathIfExists -LiteralPath "C:\flutter\bin\cache\flutter.bat.lock"
  Remove-PathIfExists -LiteralPath (Join-Path $env:LOCALAPPDATA ".dartServer")

  Get-ChildItem $env:TEMP -Directory -Filter "flutter_tools.*" -ErrorAction SilentlyContinue |
    ForEach-Object {
      Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host "Cleanup complete."

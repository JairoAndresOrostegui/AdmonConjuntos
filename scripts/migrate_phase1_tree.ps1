$ErrorActionPreference = 'Stop'
$projectId = 'admonconjuntos'
$oauthToken = gcloud auth print-access-token
if (-not $oauthToken) { throw 'No hay una sesión activa de Google Cloud CLI.' }

$headers = @{ Authorization = "Bearer $oauthToken"; 'x-goog-user-project' = $projectId }
$base = "https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents"

function FsString([string]$Value) { @{ stringValue = $Value } }
function FsBool([bool]$Value) { @{ booleanValue = $Value } }
function FsNull { @{ nullValue = $null } }
function FsArray { @{ arrayValue = @{ values = @() } } }
function FsTimestamp([datetime]$Value) { @{ timestampValue = $Value.ToUniversalTime().ToString('o') } }

function Patch-Document {
  param([string]$Path, [hashtable]$Fields)
  if ($Fields.Count -eq 0) { return }
  $mask = ($Fields.Keys | ForEach-Object { "updateMask.fieldPaths=$([uri]::EscapeDataString($_))" }) -join '&'
  $body = @{ fields = $Fields } | ConvertTo-Json -Depth 20
  Invoke-RestMethod -Method Patch -Headers $headers -ContentType 'application/json' `
    -Uri "$base/$Path`?$mask" -Body $body | Out-Null
}

function Document-Id($Document) { ($Document.name -split '/')[-1] }

$now = Get-Date
$nodes = @(
  @{ id='ROOT-JUNIN'; name='Junin II'; type='Conjunto'; parent=$null; property=$false; order=0 },
  @{ id='BLOCK-A'; name='A'; type='Manzana'; parent='ROOT-JUNIN'; property=$false; order=1 },
  @{ id='BLOCK-B'; name='B'; type='Manzana'; parent='ROOT-JUNIN'; property=$false; order=2 },
  @{ id='BLOCK-C'; name='C'; type='Manzana'; parent='ROOT-JUNIN'; property=$false; order=3 },
  @{ id='UNIT-A-01'; name='01'; type='Casa'; parent='BLOCK-A'; property=$true; order=1 },
  @{ id='UNIT-B-12'; name='12'; type='Casa'; parent='BLOCK-B'; property=$true; order=1 },
  @{ id='UNIT-C-07'; name='07'; type='Casa'; parent='BLOCK-C'; property=$true; order=1 }
)

foreach ($node in $nodes) {
  try {
    Invoke-RestMethod -Headers $headers -Uri "$base/structureNodes/$($node.id)" | Out-Null
    continue
  } catch {
    if ([int]$_.Exception.Response.StatusCode -ne 404) { throw }
  }
  Patch-Document "structureNodes/$($node.id)" @{
    name=FsString $node.name
    typeLabel=FsString $node.type
    parentId=$(if ($null -eq $node.parent) { FsNull } else { FsString $node.parent })
    isProperty=FsBool $node.property
    active=FsBool $true
    sortOrder=@{ integerValue="$($node.order)" }
    updatedAt=FsTimestamp $now
  }
}

$unitNodeIds = @{ 'UNIT-A-01'='UNIT-A-01'; 'UNIT-B-12'='UNIT-B-12'; 'UNIT-C-07'='UNIT-C-07' }
$units = Invoke-RestMethod -Headers $headers -Uri "$base/units?pageSize=100"
foreach ($unit in @($units.documents)) {
  $id = Document-Id $unit
  $changes = @{}
  if (-not $unit.fields.structureNodeId) { $changes.structureNodeId = FsString $unitNodeIds[$id] }
  if (-not $unit.fields.history) { $changes.history = FsArray }
  Patch-Document "units/$id" $changes
}

$users = Invoke-RestMethod -Headers $headers -Uri "$base/users?pageSize=100"
foreach ($user in @($users.documents)) {
  $id = Document-Id $user
  $email = $user.fields.email.stringValue
  $changes = @{}
  if (-not $user.fields.agencyName) {
    $changes.agencyName = FsString $(if ($email -eq 'residente2@juninii.demo') { 'Inmobiliaria Demo Santander' } else { '' })
  }
  if (-not $user.fields.agencyPhone) {
    $changes.agencyPhone = FsString $(if ($email -eq 'residente2@juninii.demo') { '6076000012' } else { '' })
  }
  if (-not $user.fields.isPrimary) {
    $changes.isPrimary = FsBool ($email -in @('junta2@juninii.demo', 'residente1@juninii.demo', 'residente2@juninii.demo'))
  }
  if (-not $user.fields.history) { $changes.history = FsArray }
  Patch-Document "users/$id" $changes
}

Write-Output 'Migración de fase 1 aplicada: árbol, responsables, inmobiliaria e historiales.'

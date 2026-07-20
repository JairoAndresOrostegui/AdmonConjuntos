param(
  [switch]$Force
)

$ErrorActionPreference = 'Stop'
$projectId = 'admonconjuntos'
$configSource = Get-Content (Join-Path $PSScriptRoot '..\lib\firebase_options.dart') -Raw
$apiKey = [regex]::Match($configSource, "apiKey: '([^']+)'").Groups[1].Value
if (-not $apiKey) { throw 'No se encontró la API key web de Firebase.' }

function Read-HttpError {
  param($Exception)
  if (-not $Exception.Response) { return $Exception.Message }
  $reader = New-Object System.IO.StreamReader($Exception.Response.GetResponseStream())
  try { return $reader.ReadToEnd() } finally { $reader.Dispose() }
}

function Get-AuthAccount {
  param([string]$Email, [string]$Password)
  $payload = @{ email = $Email; password = $Password; returnSecureToken = $true } | ConvertTo-Json
  try {
    return Invoke-RestMethod -Method Post -ContentType 'application/json' `
      -Uri "https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$apiKey" -Body $payload
  } catch {
    $message = Read-HttpError $_.Exception
    if ($message -match 'CONFIGURATION_NOT_FOUND|OPERATION_NOT_ALLOWED') {
      throw 'Habilita Authentication > Correo/Contraseña en Firebase Console antes de ejecutar este script.'
    }
    if ($message -notmatch 'EMAIL_EXISTS') { throw $message }
    return Invoke-RestMethod -Method Post -ContentType 'application/json' `
      -Uri "https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$apiKey" -Body $payload
  }
}

function FsString([string]$Value) { return @{ stringValue = $Value } }
function FsBool([bool]$Value) { return @{ booleanValue = $Value } }
function FsNull { return @{ nullValue = $null } }
function FsTimestamp([datetime]$Value) { return @{ timestampValue = $Value.ToUniversalTime().ToString('o') } }
function FsArray($Values) { return @{ arrayValue = @{ values = @($Values) } } }
function FsMap($Fields) { return @{ mapValue = @{ fields = $Fields } } }

$oauthToken = gcloud auth print-access-token
if (-not $oauthToken) { throw 'No hay una sesión activa de Google Cloud CLI.' }
$headers = @{ Authorization = "Bearer $oauthToken"; 'x-goog-user-project' = $projectId }
$documentsBase = "https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents"

if (-not $Force) {
  try {
    Invoke-RestMethod -Headers $headers -Uri "$documentsBase/config/condominium" | Out-Null
    throw 'Firestore ya contiene datos. Usa -Force únicamente si deseas restaurar los datos genéricos.'
  } catch {
    if ($_.Exception.Message -like 'Firestore ya contiene*') { throw }
    if ([int]$_.Exception.Response.StatusCode -ne 404) { throw }
  }
}

function Write-FirestoreDocument {
  param([string]$Path, [hashtable]$Fields)
  $body = @{ fields = $Fields } | ConvertTo-Json -Depth 30
  Invoke-RestMethod -Method Patch -Headers $headers -ContentType 'application/json' `
    -Uri "$documentsBase/$Path" -Body $body | Out-Null
}

$accounts = @(
  @{ key='admin'; email='admin@juninii.demo'; password='Admin123*'; first='Administrador'; last='Demo'; document='1000100001'; birth='1985-01-15'; phone='3001000001'; emergency='3009000001'; role='administrator'; status='nonResidentOwner'; unit=$null; external='Calle 45 # 20-18, Bucaramanga'; agency=''; agencyPhone=''; primary=$false },
  @{ key='junta1'; email='junta1@juninii.demo'; password='Junta123*'; first='Miembro Junta'; last='Uno'; document='1000200001'; birth='1979-05-08'; phone='3012000001'; emergency='3019000001'; role='boardMember'; status='residentOwner'; unit='UNIT-A-01'; external=''; agency=''; agencyPhone=''; primary=$false },
  @{ key='junta2'; email='junta2@juninii.demo'; password='Junta123*'; first='Miembro Junta'; last='Dos'; document='1000200002'; birth='1988-11-23'; phone='3012000002'; emergency='3019000002'; role='boardMember'; status='nonResidentOwner'; unit='UNIT-C-07'; external=''; agency=''; agencyPhone=''; primary=$true },
  @{ key='resident1'; email='residente1@juninii.demo'; password='Residente123*'; first='Residente Casa'; last='Uno'; document='1000300001'; birth='1992-03-18'; phone='3023000001'; emergency='3029000001'; role='resident'; status='residentOwner'; unit='UNIT-A-01'; external=''; agency=''; agencyPhone=''; primary=$true },
  @{ key='resident2'; email='residente2@juninii.demo'; password='Residente123*'; first='Residente Casa'; last='Dos'; document='1000300002'; birth='1998-07-04'; phone='3023000002'; emergency='3029000002'; role='resident'; status='tenant'; unit='UNIT-B-12'; external=''; agency='Inmobiliaria Demo Santander'; agencyPhone='6076000012'; primary=$true }
)

foreach ($account in $accounts) {
  $auth = Get-AuthAccount $account.email $account.password
  $account.uid = $auth.localId
}

$now = Get-Date
foreach ($account in $accounts) {
  $unitValue = if ($null -eq $account.unit) { FsNull } else { FsString $account.unit }
  Write-FirestoreDocument "users/$($account.uid)" @{
    firstName = FsString $account.first
    lastName = FsString $account.last
    documentType = FsString 'citizenshipId'
    documentNumber = FsString $account.document
    birthDate = FsTimestamp ([datetime]$account.birth)
    email = FsString $account.email
    phone = FsString $account.phone
    emergencyContact = FsString $account.emergency
    role = FsString $account.role
    residencyStatus = FsString $account.status
    unitId = $unitValue
    externalAddress = FsString $account.external
    agencyName = FsString $account.agency
    agencyPhone = FsString $account.agencyPhone
    isPrimary = FsBool $account.primary
    history = FsArray @()
    active = FsBool $true
    updatedAt = FsTimestamp $now
  }
}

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
  $parentValue = if ($null -eq $node.parent) { FsNull } else { FsString $node.parent }
  Write-FirestoreDocument "structureNodes/$($node.id)" @{
    name=FsString $node.name; typeLabel=FsString $node.type; parentId=$parentValue
    isProperty=FsBool $node.property; active=FsBool $true; sortOrder=@{ integerValue="$($node.order)" }; updatedAt=FsTimestamp $now
  }
}

Write-FirestoreDocument 'config/condominium' @{
  name = FsString 'Conjunto Residencial Junin II'
  nit = FsString '900.000.000-1'
  address = FsString 'Dirección pendiente de actualización'
  city = FsString 'Piedecuesta, Santander'
  propertyKind = FsString 'house'
  groupLabel = FsString 'Manzana'
  unitLabel = FsString 'Casa'
  updatedAt = FsTimestamp $now
}

$personA = FsMap @{
  id=FsString 'AUTH-A01-1'; name=FsString 'Familiar Autorizado A01'; documentType=FsString 'citizenshipId'
  documentNumber=FsString '1100000001'; birthDate=FsTimestamp ([datetime]'1995-04-12'); relationship=FsString 'Familiar'
  phone=FsString '3100000001'; entryAuthorized=FsBool $true
}
$personB = FsMap @{
  id=FsString 'AUTH-B12-1'; name=FsString 'Residente Secundario B12'; documentType=FsString 'citizenshipId'
  documentNumber=FsString '1100000012'; birthDate=FsTimestamp ([datetime]'1990-08-20'); relationship=FsString 'Cónyuge'
  phone=FsString '3100000012'; entryAuthorized=FsBool $true
}

Write-FirestoreDocument 'units/UNIT-A-01' @{
  group=FsString 'A'; number=FsString '01'; occupancyType=FsString 'ownerOccupied'; ownerName=FsString 'Propietario Genérico A01'
  ownerDocument=FsString '1000000001'; ownerPhone=FsString '3000000001'; ownerEmail=FsString 'propietario.a01@demo.com'
  agencyName=FsString ''; agencyPhone=FsString ''; structureNodeId=FsString 'UNIT-A-01'; history=FsArray @(); active=FsBool $true; authorizedPeople=FsArray @($personA); updatedAt=FsTimestamp $now
}
Write-FirestoreDocument 'units/UNIT-B-12' @{
  group=FsString 'B'; number=FsString '12'; occupancyType=FsString 'rented'; ownerName=FsString 'Propietario Genérico B12'
  ownerDocument=FsString '1000000012'; ownerPhone=FsString '3000000012'; ownerEmail=FsString 'propietario.b12@demo.com'
  agencyName=FsString 'Inmobiliaria Demo Santander'; agencyPhone=FsString '6076000012'; structureNodeId=FsString 'UNIT-B-12'; history=FsArray @(); active=FsBool $true; authorizedPeople=FsArray @($personB); updatedAt=FsTimestamp $now
}
Write-FirestoreDocument 'units/UNIT-C-07' @{
  group=FsString 'C'; number=FsString '07'; occupancyType=FsString 'vacant'; ownerName=FsString 'Propietario Genérico C07'
  ownerDocument=FsString '1000000007'; ownerPhone=FsString '3000000007'; ownerEmail=FsString 'propietario.c07@demo.com'
  agencyName=FsString ''; agencyPhone=FsString ''; structureNodeId=FsString 'UNIT-C-07'; history=FsArray @(); active=FsBool $true; authorizedPeople=FsArray @(); updatedAt=FsTimestamp $now
}

Write-Output 'Firebase inicializado: 5 cuentas, 5 perfiles, 3 propiedades y configuración del conjunto.'

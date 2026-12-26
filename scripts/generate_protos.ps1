$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $PSScriptRoot
$ProtoDir = Join-Path $RepoRoot "protos"
$OutDir = Join-Path $RepoRoot "src\sc_droid\lib\generated"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

protoc `
  "--proto_path=$ProtoDir" `
  "--dart_out=grpc:$OutDir" `
  (Join-Path $ProtoDir "sc\game\telemetry\v1\api.proto") `
  (Join-Path $ProtoDir "sc\game\telemetry\v1\types.proto")

if ($LASTEXITCODE -ne 0) {
  throw "Protocol buffer generation failed with exit code $LASTEXITCODE"
}

Write-Host "Dart gRPC stubs generated in $OutDir"
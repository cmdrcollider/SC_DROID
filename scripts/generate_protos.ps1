$OutDir = "lib/generated"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

protoc `
  --proto_path=protos `
  --dart_out=grpc:$OutDir `
  protos/sc/game/telemetry/v1/api.proto `
  protos/sc/game/telemetry/v1/types.proto

Write-Host "Dart gRPC stubs generated in $OutDir"
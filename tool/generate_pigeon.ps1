$ErrorActionPreference = "Stop"
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
  dart run pigeon --input pigeons/database.dart
  dart run pigeon --input pigeons/preferences.dart
  dart run pigeon --input pigeons/biometric.dart
  dart run pigeon --input pigeons/image_picker.dart
} finally {
  Pop-Location
}
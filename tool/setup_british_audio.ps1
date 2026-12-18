$ErrorActionPreference = "Stop"
Set-Location (Split-Path -Parent $PSScriptRoot)

Write-Host "1/4 Installing Flutter dependencies..."
flutter pub get

Write-Host "2/4 Exporting all listening & spelling texts..."
dart run tool/export_audio_texts.dart

Write-Host "3/4 Installing Node Edge TTS generator..."
npm --prefix tool install --no-audit --no-fund edge-tts-universal

Write-Host "4/4 Generating British lady (en-GB-SoniaNeural) MP3 clips..."
node tool/generate_british_audio.mjs

Write-Host "Verifying BritishVoiceService tests..."
flutter test test/british_voice_service_test.dart

$ErrorActionPreference = 'Stop'
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent $scriptDir
$build = Join-Path $root 'build_msvc'
New-Item -ItemType Directory -Force -Path $build | Out-Null

$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path $vswhere)) { throw 'Visual Studio C++ Build Tools were not found (vswhere.exe missing).' }
$vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $vs) { throw 'Install the Visual Studio C++ x64 build tools first.' }
$vcvars = Join-Path $vs 'VC\Auxiliary\Build\vcvars64.bat'
$fw = Join-Path $root 'firmware'
$mock = Join-Path $root 'tests\mocks'
$cpp = Join-Path $root 'tests\cpp'
$bat = Join-Path $build 'build_tests.bat'

@"
@echo off
call "$vcvars" >nul || exit /b 1
cl /nologo /std:c++17 /W4 /permissive- /EHsc /I"$fw" /I"$mock" "$fw\utterance_detector.cpp" "$cpp\test_utterance_detector.cpp" /Fo"$build\\" /Fe"$build\test_detector.exe" || exit /b 1
cl /nologo /std:c++17 /W4 /permissive- /EHsc /I"$fw" /I"$mock" "$fw\emg_capture.cpp" "$mock\arduino_mock.cpp" "$cpp\test_emg_capture.cpp" /Fo"$build\\" /Fe"$build\test_emg.exe" || exit /b 1
cl /nologo /std:c++17 /W4 /permissive- /EHsc /I"$fw" /I"$mock" "$fw\mqtt_segment_protocol.cpp" "$fw\mqtt_transport_adapter.cpp" "$cpp\test_mqtt_segment_protocol.cpp" /Fo"$build\\" /Fe"$build\test_mqtt.exe" || exit /b 1
"$build\test_detector.exe" || exit /b 1
"$build\test_emg.exe" || exit /b 1
"$build\test_mqtt.exe" || exit /b 1
"@ | Set-Content -Path $bat -Encoding Oem
& cmd.exe /c "`"$bat`""
if ($LASTEXITCODE -ne 0) { throw "C++ test build/run failed with exit code $LASTEXITCODE" }

python -m unittest discover -s (Join-Path $root 'tests\python') -v
if ($LASTEXITCODE -ne 0) { throw "Python tests failed with exit code $LASTEXITCODE" }
Write-Host 'ALL SOFTWARE-ONLY TESTS PASSED'

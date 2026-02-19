# timemanager_frontend

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.


PS C:\Users\alexf> & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install "build\app\outputs\flutter-apk\app-dev-release.apk"
Performing Streamed Install
adb.exe: failed to stat build\app\outputs\flutter-apk\app-dev-release.apk: No such file or directory
PS C:\Users\alexf> cd .\Epitech\
PS C:\Users\alexf\Epitech> cd .\Tp_1\T-DEV-700-project-NCE_15\frontend\
PS C:\Users\alexf\Epitech\Tp_1\T-DEV-700-project-NCE_15\frontend> & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install "apk_builds\app-dev-release.apk"
Performing Streamed Install
Success
PS C:\Users\alexf\Epitech\Tp_1\T-DEV-700-project-NCE_15\frontend> & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" reverse --list

PS C:\Users\alexf\Epitech\Tp_1\T-DEV-700-project-NCE_15\frontend> & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" reverse tcp:8080 tcp:8080
8080
PS C:\Users\alexf\Epitech\Tp_1\T-DEV-700-project-NCE_15\frontend> & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" reverse --list
UsbFfs tcp:8080 tcp:8080

# $isAdmin = ([Security.Principal.WindowsPrincipal] `
#     [Security.Principal.WindowsIdentity]::GetCurrent()
# ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

# if (-not $isAdmin) {
#     Write-Host "Please run this script as Administrator." -ForegroundColor Red
#     exit 1
# }

# # ==========================================
# # Общие настройки
# # ==========================================

# $ErrorActionPreference = "Stop"

# # ==========================================
# # Вспомогательные функции
# # ==========================================

# function Write-Section {
#     param([string]$Title)

#     Write-Host "`n==========================================" -ForegroundColor Cyan
#     Write-Host " $Title" -ForegroundColor Cyan
#     Write-Host "==========================================" -ForegroundColor Cyan
# }

# function Write-Status {
#     param(
#         [string]$Message,
#         [string]$Color = "White"
#     )

#     Write-Host "[$(Get-Date -Format 'HH:mm:ss')] $Message" -ForegroundColor $Color
# }

# # ==========================================
# # Настройка Windows
# # ==========================================

# function Set-WindowsConfiguration {

#     Write-Section "Windows Configuration"

#     try {
        
#         function Set-ExplorerConfiguration {

#             Write-Section "Explorer Configuration"

#             try {
#                 # 1. Отображение расширений файлов
#                 $advancedPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
#                 Set-ItemProperty -Path $advancedPath -Name "HideFileExt" -Value 0

#                 # 2. Отображение полного пути
#                 $cabinetPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\CabinetState"
#                 if (-not (Test-Path $cabinetPath)) {
#                     New-Item -Path $cabinetPath -Force | Out-Null
#                 }
#                 Set-ItemProperty -Path $cabinetPath -Name "FullPath" -Value 1

#                 # 3. Удаление закреплённых приложений
#                 $taskbarPath = "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar"
#                 if (Test-Path $taskbarPath) {
#                     Get-ChildItem -Path $taskbarPath -Filter "*.lnk" |
#                         Remove-Item -Force
#                 }

#                 # 4. Скрытие системных кнопок панели задач
#                 $explorerPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced\People"
#                 Set-ItemProperty -Path $explorerPath -Name "ShowCortanaButton" -Value 0
#                 Set-ItemProperty -Path $explorerPath -Name "PeopleBand" -Value 0

#                 Write-Status "Explorer configuration completed." "Green"
#             }
#             catch {
#                 Write-Status "Explorer configuration failed: $_" "Red"
#             }
#         }




#         Write-Status "Windows configuration completed." "Green"
#     }
#     catch {
#         Write-Status "Windows configuration failed: $_" "Red"
#     }
# }

# # ==========================================
# # Установка программ
# # ==========================================

# function Install-Applications {

#     Write-Section "Software Installation"

#     try {
#         # Проверка наличия winget

#         if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
#             throw "winget is not installed or unavailable."
#         }

#         # Список приложений будет добавлен здесь

#         # Цикл установки будет добавлен здесь

#         Write-Status "Software installation completed." "Green"
#     }
#     catch {
#         Write-Status "Software installation failed: $_" "Red"
#     }
# }


# Write-Section "Windows Setup Started"

# Set-WindowsConfiguration
# Install-Applications

# Write-Section "Windows Setup Finished"
$isAdmin = ([Security.Principal.WindowsPrincipal] `
    [Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host "Please run this script as Administrator." -ForegroundColor Red
    exit 1
}

# ==========================================
# Общие настройки
# ==========================================

$ErrorActionPreference = "Stop"

# ==========================================
# Вспомогательные функции
# ==========================================

function Get-Path-to {
    param([string]$name)

    Get-ChildItem HKCU:\ -Recurse -ErrorAction SilentlyContinue |
        Where-Object {
            try {
                $_.GetValueNames() -contains $name
            }
            catch {
                $false
            }
        } |
        Select-Object -ExpandProperty PSPath
}

function Write-Section {
    param([string]$Title)

    Write-Host "`n==========================================" -ForegroundColor Cyan
    Write-Host " $Title" -ForegroundColor Cyan
    Write-Host "==========================================" -ForegroundColor Cyan
}

function Write-Status {
    param(
        [string]$Message,
        [string]$Color = "White"
    )

    Write-Host "[$(Get-Date -Format 'HH:mm:ss')] $Message" -ForegroundColor $Color
}

# ==========================================
# Настройка Windows
# ==========================================

function Set-WindowsConfiguration {

    Write-Section "Windows Configuration"

    try {
        
        function Set-ExplorerConfiguration {

            Write-Section "Explorer Configuration"

            try {
                # 1. Отображение расширений файлов
                $path = Get-Path-to -name "HideFileExt"
                Set-ItemProperty -Path $path -Name "HideFileExt" -Value 0
                Write-Status "Explorer configuration completed."

                # 2. Отображение полного пути
                $cabinetPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\CabinetState"
                if (-not (Test-Path $cabinetPath)) {
                    New-Item -Path $cabinetPath -Force | Out-Null
                }
                Set-ItemProperty -Path $cabinetPath -Name "FullPath" -Value 1

                # 3. Удаление закреплённых приложений
                $taskbarPath = "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar"
                if (Test-Path $taskbarPath) {
                    Get-ChildItem -Path $taskbarPath -Filter "*.lnk" |
                        Remove-Item -Force
                }

                # 4. Скрытие системных кнопок панели задач
                $path = Get-Path-to -name "ShowCortanaButton"
                Set-ItemProperty -Path $path -Name "ShowCortanaButton" -Value 0
                
                $path = Get-Path-to -name "PeopleBand"
                Set-ItemProperty -Path $path -Name "PeopleBand" -Value 0

                Stop-Process -Name explorer -Force
                Start-Process explorer

                Write-Status "Explorer configuration completed." "Green"
            }
            catch {
                Write-Status "Explorer configuration failed: $_" "Red"
            }
       }




        function Set-InterfaceConfiguration {

            Write-Section "Interface Configuration"

            try {

                # ------------------------------------------
                # 1. Пути к разделам реестра
                # ------------------------------------------

                $personalizePath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
                $desktopPath = "HKCU:\Control Panel\Desktop"
                $mousePath = "HKCU:\Control Panel\Mouse"

                # ------------------------------------------
                # 2. Создание разделов, если их нет
                # ------------------------------------------

                foreach ($path in @($personalizePath, $desktopPath, $mousePath)) {

                    if (-not (Test-Path $path)) {
                        New-Item -Path $path -Force | Out-Null
                    }

                }

                # ------------------------------------------
                # 3. Тёмная тема
                # ------------------------------------------

                New-ItemProperty -Path $personalizePath `
                    -Name "AppsUseLightTheme" `
                    -Value 0 -PropertyType DWord -Force | Out-Null

                New-ItemProperty -Path $personalizePath `
                    -Name "SystemUsesLightTheme" `
                    -Value 0 -PropertyType DWord -Force | Out-Null


                # ------------------------------------------
                # 4. Автоматический выбор цвета
                # ------------------------------------------

                New-ItemProperty -Path $desktopPath `
                    -Name "AutoColorization" `
                    -Value 1 -PropertyType DWord -Force | Out-Null


                # ------------------------------------------
                # 5. Цвет акцента на панели задач и в меню Пуск
                # ------------------------------------------

                New-ItemProperty -Path $personalizePath `
                    -Name "ColorPrevalence" `
                    -Value 1 -PropertyType DWord -Force | Out-Null


                # ------------------------------------------
                # 6. Прозрачность интерфейса
                # ------------------------------------------

                New-ItemProperty -Path $personalizePath `
                    -Name "EnableTransparency" `
                    -Value 0 -PropertyType DWord -Force | Out-Null


                # ------------------------------------------
                # 7. Анимационные эффекты
                # ------------------------------------------

                if (-not ("Win32.AnimationSettings" -as [type])) {
                    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

namespace Win32 {
    public static class AnimationSettings {

        [DllImport("user32.dll", SetLastError = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        public static extern bool SystemParametersInfo(
            uint uiAction,
            uint uiParam,
            [MarshalAs(UnmanagedType.Bool)] ref bool pvParam,
            uint fWinIni
        );

    }
}
"@

                }

                $SPI_SETCLIENTAREAANIMATION = 0x1043
                $SPIF_UPDATEINIFILE = 0x01
                $SPIF_SENDCHANGE = 0x02

                $enableAnimation = $true

                $animationResult = [Win32.AnimationSettings]::SystemParametersInfo(
                    $SPI_SETCLIENTAREAANIMATION,
                    0,
                    [ref]$enableAnimation,
                    ($SPIF_UPDATEINIFILE -bor $SPIF_SENDCHANGE)
                )

                if (-not $animationResult) {
                    $errorCode = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
                    throw "Failed to enable Windows animations. Error code: $errorCode"
                }

                Write-Status "Windows animations enabled."


                # ------------------------------------------
                # 8. Скорость курсора мыши
                # ------------------------------------------

                if (-not ("Win32.MouseSettingsV2" -as [type])) {

                    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

namespace Win32 {
    public static class MouseSettingsV2 {

        [DllImport("user32.dll", SetLastError = true)]
        [return: MarshalAs(UnmanagedType.Bool)]
        public static extern bool SystemParametersInfo(
            uint uiAction,
            uint uiParam,
            uint pvParam,
            uint fWinIni
        );

    }
}
"@

                }

                $SPI_SETMOUSESPEED = 0x0071
                $SPIF_UPDATEINIFILE = 0x01
                $SPIF_SENDCHANGE = 0x02

                $mouseSpeed = 10

                # Сохраняем значение в реестре

                Set-ItemProperty -Path $mousePath `
                    -Name "MouseSensitivity" `
                    -Value "$mouseSpeed"

                # Применяем настройку

                $mouseResult = [Win32.MouseSettingsV2]::SystemParametersInfo(
                    $SPI_SETMOUSESPEED,
                    0,
                    $mouseSpeed,
                    ($SPIF_UPDATEINIFILE -bor $SPIF_SENDCHANGE)
                )

                if (-not $mouseResult) {
                    throw "Failed to change mouse speed."
                }

                Write-Status "Mouse speed set to $mouseSpeed." "Green"
                


                Write-Status "Interface configuration completed." "Green"

            }
            catch {
                Write-Status "Interface configuration failed: $_" "Red"
            }

        }



        Write-Status "Windows configuration completed." "Green"
    }
    catch {
        Write-Status "Windows configuration failed: $_" "Red"
    }
}

# ==========================================
# Установка программ
# ==========================================

function Install-Applications {

    Write-Section "Software Installation"

    try {
        # Проверка наличия winget

        if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
            throw "winget is not installed or unavailable."
        }

        # Список приложений будет добавлен здесь

        # Цикл установки будет добавлен здесь

        Write-Status "Software installation completed." "Green"
    }
    catch {
        Write-Status "Software installation failed: $_" "Red"
    }
}


# Write-Section "Windows Setup Started"

# Set-WindowsConfiguration
# Install-Applications

# Write-Section "Windows Setup Finished"



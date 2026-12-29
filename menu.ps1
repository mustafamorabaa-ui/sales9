# Sales9 control menu (run PowerShell as Administrator)
# Wrapped in a script block so settings and variables do not stay in the session
& {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Write-Host "Please run PowerShell as Administrator" -ForegroundColor Red
        return
    }

    # Allow local .ps1 files for this window only
    Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
    $ErrorActionPreference = "Stop"

    $root = "C:\Sales9"
    $service = "Sales9Node"

    do {
        Write-Host ""
        Write-Host "========== Sales9 ==========" -ForegroundColor Cyan
        Write-Host "1- Create Server Auto"
        Write-Host "2- Test Server"
        Write-Host "3- Stop Server"
        Write-Host "4- Add Port"
        Write-Host "5- Start Server"
        Write-Host "6- Delete Server"
        Write-Host "0- Exit"

        $choice = Read-Host "Choose a number"

        try {
            switch ($choice) {
                "1" {
                    & "$root\bin\scripts\install-service.ps1" -Root $root | Out-Host
                }
                "2" {
                    Get-Service -Name $service | Format-List Name, Status, StartType | Out-Host
                }
                "3" {
                    if ((Read-Host "Stop the server? (y/n)") -eq "y") {
                        Stop-Service -Name $service
                        Write-Host "Server stopped" -ForegroundColor Yellow
                    }
                }
                "4" {
                    $text = Read-Host "Enter server port (example 5002)"
                    $port = 0
                    if (-not [int]::TryParse($text, [ref]$port) -or $port -lt 1 -or $port -gt 65535) {
                        throw "Invalid port: $text"
                    }

                    $envPath = "$root\.env"
                    Copy-Item $envPath "$envPath.bak" -Force

                    $envText = [IO.File]::ReadAllText($envPath)
                    if ($envText -match '(?m)^S9_PORT=') {
                        $envText = $envText -replace '(?m)^S9_PORT=[^\r\n]*', "S9_PORT=$port"
                    }
                    else {
                        $envText = $envText.TrimEnd() + "`r`nS9_PORT=$port`r`n"
                    }
                    # UTF-8 without BOM
                    [IO.File]::WriteAllText($envPath, $envText)

                    & "$root\bin\scripts\install-service.ps1" -Root $root | Out-Host
                    Write-Host "Port set to $port" -ForegroundColor Green
                }
                "5" {
                    Start-Service -Name $service
                    Write-Host "Server started" -ForegroundColor Green
                }
                "6" {
                    Get-Service -Name $service | Out-Null
                    if ((Read-Host "Type DELETE to remove the server service") -ceq "DELETE") {
                        Stop-Service -Name $service -Force
                        sc.exe delete $service | Out-Host
                        if ($LASTEXITCODE -ne 0) { throw "Delete failed (code $LASTEXITCODE)" }
                        Write-Host "Server service deleted" -ForegroundColor Yellow
                    }
                    else {
                        Write-Host "Cancelled"
                    }
                }
                "0" { Write-Host "Bye" }
                default { Write-Host "Wrong choice" -ForegroundColor Yellow }
            }
        }
        catch {
            Write-Host $_ -ForegroundColor Red
        }
    } while ($choice -ne "0")
}

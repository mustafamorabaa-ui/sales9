# Sales9 control menu (run PowerShell as Administrator)
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName Microsoft.VisualBasic

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    [void][System.Windows.Forms.MessageBox]::Show("افتح PowerShell كمسؤول (Run as administrator) ثم أعد المحاولة")
    return
}

# Allow local .ps1 files for this window only
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force

$items = [ordered]@{
    "1- Create Server Auto" = {
        & "C:\Sales9\bin\scripts\install-service.ps1" -Root "C:\Sales9"
    }

    "2- Test Server" = {
        Get-Service -Name "Sales9Node" | Format-List Name, Status, StartType
    }

    "3- Stop Server" = {
        $answer = [System.Windows.Forms.MessageBox]::Show("هل تريد إيقاف السيرفر؟", "تأكيد", "YesNo", "Warning")
        if ($answer -eq "Yes") {
            Stop-Service -Name "Sales9Node"
            Write-Host "Service stopped" -ForegroundColor Yellow
        }
    }

    "4- Add Port" = {
        $text = [Microsoft.VisualBasic.Interaction]::InputBox("أدخل رقم المنفذ (مثال: 5002)", "المنفذ")
        if ($text -eq "") { return }

        $port = 0
        if (-not [int]::TryParse($text, [ref]$port) -or $port -lt 1 -or $port -gt 65535) {
            throw "Invalid port: $text"
        }

        $envPath = "C:\Sales9\.env"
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

        & "C:\Sales9\bin\scripts\install-service.ps1" -Root "C:\Sales9"
        Write-Host "Port set to $port" -ForegroundColor Green
    }
}

$form = New-Object System.Windows.Forms.Form
$form.Text = "Sales9"
$form.Width = 420
$form.Height = 300
$form.StartPosition = "CenterScreen"

$panel = New-Object System.Windows.Forms.FlowLayoutPanel
$panel.Dock = "Fill"
$panel.FlowDirection = "TopDown"
$panel.WrapContents = $false
$panel.AutoScroll = $true
$form.Controls.Add($panel)

foreach ($name in $items.Keys) {
    $button = New-Object System.Windows.Forms.Button
    $button.Text = $name
    $button.Width = 370
    $button.Height = 45
    $button.Tag = $items[$name]
    $button.Add_Click({
        $ErrorActionPreference = "Stop"
        try {
            & $this.Tag | Out-Host
            Write-Host "Done"
        }
        catch {
            Write-Host $_ -ForegroundColor Red
            [void][System.Windows.Forms.MessageBox]::Show("$_", "خطأ")
        }
    })
    $panel.Controls.Add($button)
}

[void]$form.ShowDialog()

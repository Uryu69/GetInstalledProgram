$ErrorActionPreference = "SilentlyContinue"
<#
.SYNOPSIS
This simple script helps you to get the list of installed prog on your computer by querying the registry and also get their uninstall string.

.DESCRIPTION
import the function in your powershell profile to use it as a native command. It will return a table of installed prog with their uninstall string.

.PARAMETER ProgramName
This parameter is optional. If you provide a program name, it will return the list of installed prog that match the name. If you don't provide a program name, it will return all installed prog.

.PARAMETER Uninstall
This parameter will trigger the uninstall of the program you havve program name for. It will return the uninstall string of the program.
#>

Function Get-InstalledProgram{

    
    param(
        [Parameter(Mandatory=$false)]
        [string]$ProgramName,
        [switch]$Uninstall,
        [hashtable]$ProcessMap = @{
            "Google Chrome" = @("chrome")
            "Mozilla Firefox" = @("firefox")
            "Visual Studio Code" = @("code", "vscode")
            "7-Zip" = @("7zFM","7zG", "7z")
        }    
    ) 
    
    
    $registryPath = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall", 
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\"
    )

    $programs = get-childitem -path $registryPath | get-itemproperty -Name DisplayName, UninstallString | where-object { $_.DisplayName -and ($_.DisplayName -like "*$ProgramName*") -and $_.UninstallString }

   if(-not $programs){
    Write-warning "No installed prog found matching '$ProgramName'."
    return
   }
   if(-not $Uninstall){
        $programs | Select-Object DisplayName, UninstallString | Format-Table -AutoSize
        return
    }

    #What Happens if -Uninstall switch is provided. 
    foreach($prog in $programs){
        Write-Host "Preparing to uninstall $($prog.DisplayName)..." -ForegroundColor Cyan

        $processToStop = @()
        foreach($key in $ProcessMap.Keys){
            if($prog.DisplayName -like "*$key*"){
                $processToStop += $ProcessMap[$key]
            }
        }
        
        $keyWord = ($prog.DisplayName -split '\s+')[0]
        if ($keyWord.Length -ge 3){
            $processToStop += $keyWord
        }

        foreach($procName in ($processToStop | select-object -Unique)){
            $processFound = Get-process -Name $procName -ErrorAction SilentlyContinue
            if($processFound){
                Write-Warning "Stopping process $($processFound.ProcessName) with ID $($processFound.Id) related to $($prog.DisplayName)..."
                $processFound | Stop-Process -Force -ErrorAction SilentlyContinue
            }
        }
        Start-Sleep -seconds 2
        $cmd = $prog.UninstallString.Trim()

        if($cmd -match "(?i)msiexec"){
            #Extract the GUID from MSI if it comes in the string to force the silent/clean uninstall
            if($cmd -match "\{[0-9A-Fa-f\-]{36}\}"){
                $guid = $matches[0]
                write-host "Uninstalling $($prog.DisplayName) using MSIEXEC with GUID $guid..." -ForegroundColor Yellow
                Start-Process -FilePath "msiexec.exe" -ArgumentList "/x $guid /qn /norestart" -Wait -NoNewWindow

            }
            else{
                #Clean the /I if it appears and replace it with /x to force the silent/clean uninstall
                $argsMsi = ($cmd -replace "(?i)^msiexec(\.exe)?\s*","") -replace "(?i)/I", "/x"
                write-host "Uninstalling $($prog.DisplayName) using MSIEXEC with arguments $argsMsi..." -ForegroundColor Yellow
                Start-Process -FilePath "msiexec.exe" -ArgumentList "$argsMsi /qn /norestart" -Wait -NoNewWindow
            }
         }
        else{
            #If the UninstallString comes with quotes: "C:\Path\uninstall.exe" /Silent"
            if($cmd.StartsWith('"')){
                $endQuote = $cmd.indexOf('"', 1)
                $exePath = $cmd.Substring(1, $endQuote - 1)
                $restArgs = $cmd.Substring($endQuote + 1).Trim()
            }
            else{
                $parts = $cmd -split '\s+', 2
                $exePath = $parts[0]
                $restArgs = if($parts.Length -gt 1) { $parts[1] } else { "" }
            }

            if(test-path $exePath){
                Write-Host "Executing: $exePath $restArgs" -ForegroundColor Yellow
                Start-Process -FilePath $exePath -ArgumentList $restArgs -Wait
            }
            else{
                Write-Host "Uninstall executable not found: $exePath" -ForegroundColor Red
            }
         }
    }

    
    

    

    
}

$ErrorActionPreference = "SilentlyContinue"
<#
.SYNOPSIS
This simple script helps you to get the list of installed programs on your computer by querying the registry and also get their uninstall string.

.DESCRIPTION
import the function in your powershell profile to use it as a native command. It will return a table of installed programs with their uninstall string.

.PARAMETER ProgramName
This parameter is optional. If you provide a program name, it will return the list of installed programs that match the name. If you don't provide a program name, it will return all installed programs.

.PARAMETER Uninstall
This parameter will trigger the uninstall of the program you havve program name for. It will return the uninstall string of the program.
#>



Function Get-InstalledProgram{

    #[CmdletBinding( PositionalBinding=$false)]
    param(
        [Parameter(Mandatory=$false,Position=0)]
        [string]$ProgramName,
        [parameter(Mandatory=$false,Position=1)]
        [switch]$Uninstall
        
    )

    $programs = get-childitem -path HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall | get-itemproperty -Name DisplayName, UninstallString | where-object { $_.DisplayName -like "*$ProgramName*" }

    

    foreach($program in $programs){

        $tableOfPrograms = [PSCustomObject]@{

            Name = $program.DisplayName  
            Uninstall = $program.UninstallString

        }

        if($null -ne $tableOfPrograms.Name -and $null -ne $tableOfPrograms.Uninstall){
           # $tableOfPrograms.Name = $program.InstallSource
            $tableOfPrograms
        }   
        

    
    }

    if($Uninstall){
        
        $programToUninstall = $programs | where-object { $_.DisplayName -like "*$ProgramName*" }
        if($null -ne $programToUninstall){
            Write-Host "Uninstalling $($programToUninstall.DisplayName) ..." -ForegroundColor Yellow -BackgroundColor Black

            $uninstaller = Start-Process -FilePath $programToUninstall.UninstallString -Wait
            start-sleep -Seconds 2

            if($uninstaller.ExitCode -in @(1602,1223)){
                Write-Host "Uninstallation cancelled by user."    -foregroconundColor Yellow -BackgroundColor Black
            }else{

                Write-Host "$($programToUninstall.DisplayName) has been uninstalled." -ForegroundColor Green -BackgroundColor Black
            }
        }else{
            Write-Host "Not uninstall string available." -ForegroundColor Red -BackgroundColor Black
        }


    }
}




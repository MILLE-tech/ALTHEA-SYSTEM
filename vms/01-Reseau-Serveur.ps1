# =====================================================================
# 01 - NOM ET ADRESSE IP D'UN SERVEUR  (a lancer DANS la VM, PowerShell admin)
#
# CE QUE FAIT CE SCRIPT
#   - Donne a la machine son nom (DC1 ou DC2)
#   - Lui met son adresse IP fixe, en 192.168.10.0/24
#   - Redemarre la machine
#
# POURQUOI
#   Un controleur de domaine doit avoir une IP fixe et un nom definitif
#   avant d'etre installe. Toute l'infra Althea repose sur ces adresses.
#
# EXEMPLES
#   Dans la VM DC1 :  .\01-Reseau-Serveur.ps1 -Nom DC1 -IP 192.168.10.10
#   Dans la VM DC2 :  .\01-Reseau-Serveur.ps1 -Nom DC2 -IP 192.168.10.20
# =====================================================================
param(
    [Parameter(Mandatory)][ValidateSet("DC1", "DC2")][string]$Nom,
    [Parameter(Mandatory)][string]$IP,
    [string]$DnsServeur = "192.168.10.10"          # DC1 sert de DNS a tout le monde
)
$ErrorActionPreference = 'Stop'

$carte = Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1
Set-NetIPInterface -InterfaceIndex $carte.ifIndex -Dhcp Disabled
Get-NetIPAddress -InterfaceIndex $carte.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Remove-NetIPAddress -Confirm:$false
New-NetIPAddress -InterfaceIndex $carte.ifIndex -IPAddress $IP -PrefixLength 24 | Out-Null
Set-DnsClientServerAddress -InterfaceIndex $carte.ifIndex -ServerAddresses $DnsServeur

Write-Host "[OK] IP $IP/24, DNS $DnsServeur, aucune passerelle"

# Autorise le ping (regle "Partage de fichiers et d'imprimantes - Demande d'echo ICMPv4 entrant")
Get-NetFirewallRule -Name "FPS-ICMP4-ERQ-In" | Enable-NetFirewallRule
Write-Host "[OK] Ping autorise dans le pare-feu"
if ($env:COMPUTERNAME -ne $Nom) { Rename-Computer -NewName $Nom -Force -Restart }
else { Write-Host "[..] Le nom est deja $Nom" }

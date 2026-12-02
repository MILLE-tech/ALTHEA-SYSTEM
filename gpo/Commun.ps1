# =====================================================================
# Commun.ps1  -  NE PAS LANCER SEUL
# Contient les reglages utilises par tous les autres scripts
# (nom du domaine, sites, services, mot de passe de depart...).
# Si quelque chose doit changer (ex : nom du poste), c'est ici.
# =====================================================================
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory, GroupPolicy

$dom      = Get-ADDomain
$DN       = $dom.DistinguishedName          # DC=corp,DC=althea,DC=test
$NetBIOS  = $dom.NetBIOSName                # ALTHEA

$Sites    = "Paris", "Geneve"
$Services = "Direction", "RH", "Finance", "Commercial", "IT"

$MotDePasse = "Respons11"                # mot de passe provisoire des comptes crees
$NomPoste   = "CLIENT"                      # nom du poste de test
$SitePoste  = "Paris"                       # site ou ranger ce poste

$FileServer = "$env:COMPUTERNAME.$($dom.DNSRoot)"        # serveur qui heberge les partages
$GroupsOU   = "OU=Groupes,OU=Paris,OU=Althea,$DN"
$UserOUs    = $Sites | ForEach-Object { "OU=Utilisateurs,OU=$_,OU=Althea,$DN" }
$PcOUs      = $Sites | ForEach-Object { "OU=Ordinateurs,OU=$_,OU=Althea,$DN" }

# Cree la GPO si elle n'existe pas, puis la relie aux OU voulues
function Initialize-Gpo {
    param([string]$Name, [string[]]$Targets, [ValidateSet('User', 'Computer')][string]$Scope)
    $gpo = Get-GPO -Name $Name -ErrorAction SilentlyContinue
    if (-not $gpo) { $gpo = New-GPO -Name $Name; Write-Host "[OK] GPO creee : $Name" }
    else           { Write-Host "[..] GPO deja la : $Name" }
    if ($Scope -eq 'User') { $gpo.GpoStatus = 'ComputerSettingsDisabled' }
    else                   { $gpo.GpoStatus = 'UserSettingsDisabled' }
    foreach ($t in $Targets) {
        $liee = (Get-GPInheritance -Target $t).GpoLinks | Where-Object { $_.DisplayName -eq $Name }
        if (-not $liee) { New-GPLink -Name $Name -Target $t -LinkEnabled Yes | Out-Null; Write-Host "     liee a $t" }
    }
    return $gpo
}

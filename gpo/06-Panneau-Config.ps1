# =====================================================================
# 06 - BLOQUER LE PANNEAU DE CONFIGURATION
#
# CE QUE FAIT CE SCRIPT
#   - Cree la GPO "ALTHEA - Panneau de configuration"
#   - La relie aux utilisateurs de Direction, RH, Finance et Commercial
#     (PAS au service IT, qui doit pouvoir administrer les postes)
#   - Interdit l'ouverture du Panneau de configuration et des Parametres
#
# POURQUOI
#   Un utilisateur ne doit pas pouvoir changer la configuration du poste.
# =====================================================================
. "$PSScriptRoot\Commun.ps1"

$cibles = foreach ($site in $Sites) {
    foreach ($svc in ($Services | Where-Object { $_ -ne "IT" })) {
        "OU=$svc,OU=Utilisateurs,OU=$site,OU=Althea,$DN"
    }
}
$gpo = Initialize-Gpo -Name "ALTHEA - Panneau de configuration" -Targets $cibles -Scope User
Set-GPRegistryValue -Name $gpo.DisplayName `
    -Key "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer" `
    -ValueName NoControlPanel -Type DWord -Value 1 | Out-Null
Write-Host "[OK] Panneau de configuration bloque (sauf service IT)"

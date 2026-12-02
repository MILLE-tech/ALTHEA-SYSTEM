# =====================================================================
# LANCER-TOUT  -  A EXECUTER SUR LE SERVEUR DC1 (administrateur)
#
# Lance dans l'ordre les 7 scripts :
#   01 - groupes, utilisateurs, poste
#   02 - fond d'ecran
#   03 - lecteurs reseau
#   04 - verrouillage 5 min
#   05 - politique de mot de passe
#   06 - panneau de configuration bloque
#   07 - image de l'ecran de verrouillage
# Peut etre relance sans risque : ce qui existe deja n'est pas recree.
# =====================================================================
$ErrorActionPreference = 'Stop'
Get-ChildItem $PSScriptRoot | Unblock-File

foreach ($s in "01-Utilisateurs-et-Poste.ps1", "02-Fond-ecran.ps1", "03-Lecteurs.ps1", "04-Verrouillage.ps1", "05-Mot-de-passe.ps1", "06-Panneau-Config.ps1", "07-Ecran-Verrouillage.ps1") {
    Write-Host "`n>>> $s" -ForegroundColor Cyan
    & "$PSScriptRoot\$s"
}
Write-Host "`nTERMINE. Etape suivante : lancer Joindre-Poste-CLIENT.ps1 sur le poste CLIENT." -ForegroundColor Green

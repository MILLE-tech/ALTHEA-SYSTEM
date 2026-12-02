# =====================================================================
# 05 - POLITIQUE DE MOT DE PASSE ET DE VERROUILLAGE DE COMPTE
#
# CE QUE FAIT CE SCRIPT
#   - Impose des regles sur les mots de passe de TOUT le domaine :
#       longueur minimale, complexite, changement tous les 90 jours,
#       memoire des anciens mots de passe
#   - Bloque un compte 15 minutes apres 5 mots de passe errones
#
# POURQUOI
#   Dans Active Directory, ces regles s'appliquent a tout le domaine
#   (pas a une OU) : c'est le reglage de la "Default Domain Policy".
#   Evite les mots de passe faibles et les attaques par essais repetes.
#
# A SAVOIR : pour un vrai poste en production, mettre $LongueurMin a 12.
#   Les mots de passe de test (Respons11...) font 9 caracteres.
# =====================================================================
. "$PSScriptRoot\Commun.ps1"

$LongueurMin = 8        # nombre minimum de caracteres
$DureeJours  = 90       # un mot de passe expire apres 90 jours
$Historique  = 5        # on ne peut pas reprendre les 5 derniers
$EssaisMax   = 5        # essais errones avant blocage
$BlocageMin  = 15       # duree du blocage en minutes

Set-ADDefaultDomainPasswordPolicy -Identity $dom.DNSRoot `
    -MinPasswordLength $LongueurMin -ComplexityEnabled $true `
    -MaxPasswordAge ([TimeSpan]::FromDays($DureeJours)) -MinPasswordAge ([TimeSpan]::FromDays(1)) `
    -PasswordHistoryCount $Historique `
    -LockoutThreshold $EssaisMax `
    -LockoutDuration ([TimeSpan]::FromMinutes($BlocageMin)) `
    -LockoutObservationWindow ([TimeSpan]::FromMinutes($BlocageMin))
Write-Host "[OK] Mots de passe : $LongueurMin car. min, complexe, change tous les $DureeJours jours"
Write-Host "[OK] Blocage du compte $BlocageMin min apres $EssaisMax essais errones"

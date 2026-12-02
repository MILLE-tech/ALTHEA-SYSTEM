# =====================================================================
# 07 - IMAGE DE L'ECRAN DE VERROUILLAGE
#
# CE QUE FAIT CE SCRIPT
#   - Copie l'image Althea dans le dossier NETLOGON du serveur
#   - Cree la GPO "ALTHEA - Ecran de verrouillage" reliee aux ordinateurs
#   - Impose cette image sur l'ecran de verrouillage et de connexion
#
# POURQUOI
#   Tous les postes affichent l'image de l'entreprise avant la connexion.
#
# A SAVOIR : Windows ne respecte ce reglage que sur les editions
#   Entreprise ou Education (pas sur Pro).
#   Pour une autre image, remplacer althea-lockscreen.jpg dans ce dossier.
# =====================================================================
. "$PSScriptRoot\Commun.ps1"

$image = Join-Path $PSScriptRoot "althea-lockscreen.jpg"
if (-not (Test-Path $image)) { $image = Join-Path $PSScriptRoot "althea-wallpaper.jpg" }
if (-not (Test-Path $image)) { throw "Aucune image trouvee dans $PSScriptRoot" }

$dossier = "\\$($dom.DNSRoot)\NETLOGON\Wallpaper"
New-Item -ItemType Directory -Path $dossier -Force | Out-Null
Copy-Item $image "$dossier\althea-lockscreen.jpg" -Force

$gpo = Initialize-Gpo -Name "ALTHEA - Ecran de verrouillage" -Targets $PcOUs -Scope Computer
$cle = "HKLM\Software\Policies\Microsoft\Windows\Personalization"
Set-GPRegistryValue -Name $gpo.DisplayName -Key $cle -ValueName LockScreenImage -Type String -Value "$dossier\althea-lockscreen.jpg" | Out-Null
Set-GPRegistryValue -Name $gpo.DisplayName -Key $cle -ValueName NoChangingLockScreen -Type DWord -Value 1 | Out-Null
Write-Host "[OK] Image de l'ecran de verrouillage imposee"

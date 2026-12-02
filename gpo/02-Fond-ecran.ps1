# =====================================================================
# 02 - FOND D'ECRAN OBLIGATOIRE
#
# CE QUE FAIT CE SCRIPT
#   - Copie l'image du fond d'ecran sur le serveur (dossier NETLOGON)
#   - Cree la GPO "ALTHEA - Fond ecran" et la relie aux utilisateurs
#   - Impose ce fond et empeche l'utilisateur de le changer
#
# POURQUOI
#   Tous les postes de l'entreprise ont le meme fond d'ecran Althea System.
#   NETLOGON est un dossier lisible par tous les utilisateurs du domaine.
# =====================================================================
. "$PSScriptRoot\Commun.ps1"

$image = Join-Path $PSScriptRoot "althea-wallpaper.jpg"
if (-not (Test-Path $image)) { throw "Image introuvable : $image" }

$dossier = "\\$($dom.DNSRoot)\NETLOGON\Wallpaper"
New-Item -ItemType Directory -Path $dossier -Force | Out-Null
Copy-Item $image "$dossier\althea-wallpaper.jpg" -Force

$gpo = Initialize-Gpo -Name "ALTHEA - Fond ecran" -Targets $UserOUs -Scope User
$cle = "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies"
Set-GPRegistryValue -Name $gpo.DisplayName -Key "$cle\System" -ValueName Wallpaper      -Type String -Value "$dossier\althea-wallpaper.jpg" | Out-Null
Set-GPRegistryValue -Name $gpo.DisplayName -Key "$cle\System" -ValueName WallpaperStyle -Type String -Value "10" | Out-Null   # 10 = remplir
Set-GPRegistryValue -Name $gpo.DisplayName -Key "$cle\ActiveDesktop" -ValueName NoChangingWallPaper -Type DWord -Value 1 | Out-Null
Write-Host "[OK] Fond d'ecran impose"

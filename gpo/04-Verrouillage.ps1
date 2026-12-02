# =====================================================================
# 04 - VERROUILLAGE AUTOMATIQUE DU POSTE (5 MINUTES)
#
# CE QUE FAIT CE SCRIPT
#   - Cree la GPO "ALTHEA - Verrouillage" et la relie aux ordinateurs
#   - Verrouille la session apres 5 minutes sans toucher clavier/souris
#
# POURQUOI
#   Evite qu'une personne utilise un poste laisse ouvert (securite).
# =====================================================================
. "$PSScriptRoot\Commun.ps1"

$Minutes = 5
$gpo = Initialize-Gpo -Name "ALTHEA - Verrouillage" -Targets $PcOUs -Scope Computer
Set-GPRegistryValue -Name $gpo.DisplayName `
    -Key "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\System" `
    -ValueName InactivityTimeoutSecs -Type DWord -Value ($Minutes * 60) | Out-Null
Write-Host "[OK] Verrouillage apres $Minutes minutes"

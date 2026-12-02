# =====================================================================
# 02 - INSTALLATION DE L'ANNUAIRE ACTIVE DIRECTORY  (sur DC1, PowerShell admin)
#
# CE QUE FAIT CE SCRIPT
#   - Installe Active Directory et le DNS
#   - Cree le domaine corp.althea.test (nom court ALTHEA)
#   - Redemarre DC1 tout seul a la fin (c'est normal)
#
# POURQUOI
#   C'est le coeur de l'infra : comptes, ordinateurs, GPO et DNS du domaine.
#   Apres le redemarrage, ouvrir la session avec ALTHEA\Administrateur
#   (meme mot de passe que l'administrateur local choisi a l'installation).
# =====================================================================
$ErrorActionPreference = 'Stop'
$MotDePasseRestauration = ConvertTo-SecureString "Respons11" -AsPlainText -Force   # mot de passe de secours AD

Install-WindowsFeature AD-Domain-Services, DNS -IncludeManagementTools | Out-Null

Install-ADDSForest -DomainName "corp.althea.test" -DomainNetbiosName "ALTHEA" `
    -ForestMode WinThreshold -DomainMode WinThreshold `
    -InstallDns -CreateDnsDelegation:$false `
    -SafeModeAdministratorPassword $MotDePasseRestauration -Force

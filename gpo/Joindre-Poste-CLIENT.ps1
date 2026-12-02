# =====================================================================
# JOINDRE-POSTE-CLIENT  -  A EXECUTER SUR LE POSTE CLIENT (administrateur)
#
# CE QUE FAIT CE SCRIPT
#   - Remet le poste en DHCP : il recoit IP + DNS (DC1) du serveur DHCP
#   - Autorise le ping dans le pare-feu
#   - Renomme le poste en CLIENT (1er lancement : redemarre, puis relancer)
#   - Ajoute le poste au domaine corp.althea.test (s'il n'y est pas deja)
#   - Redemarre le poste
#
# POURQUOI
#   Un poste ne peut recevoir les GPO que s'il fait partie du domaine.
#   Le compte du poste a deja ete place dans la bonne OU par le script 01.
#   Un mot de passe administrateur du domaine sera demande.
# =====================================================================
$Domaine = "corp.althea.test"
$NomPoste = "CLIENT"

# IP et DNS viennent du DHCP de DC1 (comme dans l'infra de l'equipe), rien de fixe
Get-NetAdapter | Where-Object Status -eq 'Up' | ForEach-Object {
    Set-NetIPInterface -InterfaceIndex $_.ifIndex -Dhcp Enabled
    Set-DnsClientServerAddress -InterfaceIndex $_.ifIndex -ResetServerAddresses
}
ipconfig /renew | Out-Null
Get-NetFirewallRule -Name "FPS-ICMP4-ERQ-In" | Enable-NetFirewallRule

if ((Get-CimInstance Win32_ComputerSystem).PartOfDomain) {
    Write-Host "Poste deja dans le domaine. Mise a jour des GPO..."
    gpupdate /force
    return
}

# Le compte CLIENT existe deja dans AD : le PC doit porter ce nom AVANT de rejoindre le domaine
if ($env:COMPUTERNAME -ne $NomPoste) {
    Write-Host "Renommage du poste en $NomPoste, puis redemarrage. RELANCER ensuite ce script."
    Rename-Computer -NewName $NomPoste -Force
    Restart-Computer -Force
    return
}

$cred = Get-Credential -Message "Compte administrateur du domaine (ex : ALTHEA\Administrateur)"
Add-Computer -DomainName $Domaine -Credential $cred -Restart

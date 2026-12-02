# =====================================================================
# 01 - GROUPES, UTILISATEURS ET POSTE
#
# CE QUE FAIT CE SCRIPT
#   - Cree un groupe par service (GG_Direction, GG_RH, ...)
#   - Cree 1 utilisateur par service et par site (ex : rh.paris)
#     avec un mot de passe provisoire (a changer a la 1ere connexion)
#   - Met chaque utilisateur dans le groupe de son service
#   - Range le poste CLIENT dans l'OU Ordinateurs du site Paris
#
# POURQUOI
#   - Les groupes servent a donner les acces aux dossiers partages
#   - Les utilisateurs sont necessaires pour tester les GPO
#   - Le poste doit etre dans la bonne OU pour recevoir la GPO de verrouillage
# =====================================================================
. "$PSScriptRoot\Commun.ps1"

# --- Groupes ---------------------------------------------------------
foreach ($svc in $Services) {
    $g = "GG_$svc"
    if (-not (Get-ADGroup -Filter "Name -eq '$g'")) {
        New-ADGroup -Name $g -SamAccountName $g -GroupScope Global -GroupCategory Security -Path $GroupsOU
        Write-Host "[OK] Groupe cree : $g"
    }
}

# --- Utilisateurs ----------------------------------------------------
$mdp = ConvertTo-SecureString $MotDePasse -AsPlainText -Force
foreach ($site in $Sites) {
    foreach ($svc in $Services) {
        $sam = "$($svc.ToLower()).$($site.ToLower())"
        $ou  = "OU=$svc,OU=Utilisateurs,OU=$site,OU=Althea,$DN"
        if (-not (Get-ADUser -Filter "SamAccountName -eq '$sam'")) {
            New-ADUser -Name "$svc $site" -GivenName $svc -Surname $site `
                -SamAccountName $sam -UserPrincipalName "$sam@$($dom.DNSRoot)" `
                -Path $ou -AccountPassword $mdp -Enabled $true -ChangePasswordAtLogon $true
            Write-Host "[OK] Utilisateur cree : $sam"
        }
        Add-ADGroupMember -Identity "GG_$svc" -Members $sam
    }
}

# --- Poste -----------------------------------------------------------
$ouPoste = "OU=Ordinateurs,OU=$SitePoste,OU=Althea,$DN"
$pc = Get-ADComputer -Filter "Name -eq '$NomPoste'"
if (-not $pc) {
    New-ADComputer -Name $NomPoste -Path $ouPoste -Enabled $true
    Write-Host "[OK] Poste $NomPoste prepare dans $ouPoste"
} elseif ($pc.DistinguishedName -notlike "*,$ouPoste") {
    Move-ADObject -Identity $pc.DistinguishedName -TargetPath $ouPoste
    Write-Host "[OK] Poste $NomPoste deplace dans $ouPoste"
} else {
    Write-Host "[..] Poste $NomPoste deja au bon endroit"
}

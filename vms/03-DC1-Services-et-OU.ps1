# =====================================================================
# 03 - DNS, DHCP ET OU  (sur DC1, apres le redemarrage, PowerShell admin)
#
# CE QUE FAIT CE SCRIPT
#   1. DNS  : cree la zone inverse 10.168.192.in-addr.arpa et le PTR de DC1
#   2. DHCP : installe le DHCP et cree l'etendue "Paris Post"
#             (192.168.10.100 a .199, exclusion .150 a .159 = 90 baux,
#              options DNS = DC1 et domaine corp.althea.test, sans passerelle)
#   3. OU   : cree l'arborescence Althea > Paris / Geneve > Groupes,
#             Ordinateurs, Utilisateurs > Direction, RH, Finance, Commercial, IT
#
# POURQUOI
#   Les postes recoivent leur IP automatiquement (DHCP), les noms se
#   resolvent dans les deux sens (DNS) et les OU sont necessaires
#   aux scripts GPO (dossier althea-gpo).
# =====================================================================
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory, DnsServer

# --- 1. DNS ----------------------------------------------------------
if (-not (Get-DnsServerZone -Name "10.168.192.in-addr.arpa" -ErrorAction SilentlyContinue)) {
    Add-DnsServerPrimaryZone -NetworkId "192.168.10.0/24" -ReplicationScope Domain
}
Add-DnsServerResourceRecordPtr -ZoneName "10.168.192.in-addr.arpa" -Name "10" -PtrDomainName "dc1.corp.althea.test" -ErrorAction SilentlyContinue
Write-Host "[OK] DNS pret (DC2 reste autonome : pas d'enregistrement)"

# --- 2. DHCP ---------------------------------------------------------
Install-WindowsFeature DHCP -IncludeManagementTools | Out-Null
Add-DhcpServerSecurityGroup -ErrorAction SilentlyContinue
Add-DhcpServerInDC -DnsName "dc1.corp.althea.test" -IPAddress 192.168.10.10 -ErrorAction SilentlyContinue
Restart-Service DHCPServer
if (-not (Get-DhcpServerv4Scope -ScopeId 192.168.10.0 -ErrorAction SilentlyContinue)) {
    Add-DhcpServerv4Scope -Name "Paris Post" -StartRange 192.168.10.100 -EndRange 192.168.10.199 `
        -SubnetMask 255.255.255.0 -State Active
}
Add-DhcpServerv4ExclusionRange -ScopeId 192.168.10.0 -StartRange 192.168.10.150 -EndRange 192.168.10.159 -ErrorAction SilentlyContinue
Set-DhcpServerv4OptionValue -ScopeId 192.168.10.0 -DnsServer 192.168.10.10 -DnsDomain "corp.althea.test"
Write-Host "[OK] DHCP pret (etendue Paris Post, exclusion .150 a .159)"

# --- 3. Unites d'organisation ----------------------------------------
$base     = (Get-ADDomain).DistinguishedName
$services = "Direction", "RH", "Finance", "Commercial", "IT"
function New-Ou($nom, $chemin) {
    if (-not (Get-ADOrganizationalUnit -Filter "Name -eq '$nom'" -SearchBase $chemin -SearchScope OneLevel)) {
        New-ADOrganizationalUnit -Name $nom -Path $chemin
    }
}
New-Ou "Althea" $base
$racine = "OU=Althea,$base"
"Serveurs", "Admins" | ForEach-Object { New-Ou $_ $racine }
foreach ($site in "Paris", "Geneve") {
    New-Ou $site $racine
    $s = "OU=$site,$racine"
    "Utilisateurs", "Ordinateurs", "Groupes" | ForEach-Object { New-Ou $_ $s }
    $services | ForEach-Object { New-Ou $_ "OU=Utilisateurs,$s" }
}
Write-Host "[OK] OU creees"
Write-Host "`nInfra prete. Etape suivante : lancer althea-gpo\Lancer-Tout.ps1 sur DC1."

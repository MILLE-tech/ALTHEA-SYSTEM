# =====================================================================
# 03 - LECTEURS RESEAU PARTAGES (Z:, Y:, X:, W:)
#
# CE QUE FAIT CE SCRIPT
#   - Cree 4 dossiers partages sur le serveur (C:\Partages\...)
#   - Donne l'acces uniquement aux bons groupes
#   - Cree la GPO "ALTHEA - Lecteurs reseau" qui connecte automatiquement
#     chaque lecteur a l'ouverture de session
#
#   Lettre  Partage    Qui y a acces
#   Z:      Commun     tous les services
#   Y:      Direction  Direction
#   X:      RH         RH + Direction
#   W:      Finance    Finance + Direction
#
# POURQUOI
#   Chacun retrouve ses fichiers au meme endroit, et ne voit pas
#   les dossiers des autres services. Lettres en ordre inverse (Z, Y, X, W).
# =====================================================================
. "$PSScriptRoot\Commun.ps1"

$Racine = "C:\Partages"
$Partages = @(
    @{ Lettre = "Z"; Nom = "Commun";    Groupes = @($Services | ForEach-Object { "GG_$_" }) },
    @{ Lettre = "Y"; Nom = "Direction"; Groupes = @("GG_Direction") },
    @{ Lettre = "X"; Nom = "RH";        Groupes = @("GG_RH", "GG_Direction") },
    @{ Lettre = "W"; Nom = "Finance";   Groupes = @("GG_Finance", "GG_Direction") }
)

# --- 1. Dossiers, partages et droits ----------------------------------
$tous = (New-Object Security.Principal.SecurityIdentifier 'S-1-1-0').Translate([Security.Principal.NTAccount]).Value
foreach ($p in $Partages) {
    $dossier = Join-Path $Racine $p.Nom
    New-Item -ItemType Directory -Path $dossier -Force | Out-Null
    try   { Get-SmbShare -Name $p.Nom -ErrorAction Stop | Out-Null }
    catch { New-SmbShare -Name $p.Nom -Path $dossier -FullAccess $tous | Out-Null }

    $droits = @('/grant:r', '*S-1-5-18:(OI)(CI)F', '/grant:r', '*S-1-5-32-544:(OI)(CI)F')   # Systeme + Administrateurs
    foreach ($g in $p.Groupes) { $droits += '/grant:r'; $droits += "$NetBIOS\${g}:(OI)(CI)M" }
    & icacls $dossier /inheritance:r @droits | Out-Null
    Write-Host "[OK] $($p.Lettre): \\$FileServer\$($p.Nom)"
}

# --- 2. GPO qui connecte les lecteurs ---------------------------------
$gpo  = Initialize-Gpo -Name "ALTHEA - Lecteurs reseau" -Targets $UserOUs -Scope User
$date = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$xml  = @"
<?xml version="1.0" encoding="utf-8"?>
<Drives clsid="{8FDDCC1A-0C3C-43cd-A6B4-71A6DF20DA8C}">

"@
foreach ($p in $Partages) {
    $L = $p.Lettre
    $filtres = for ($k = 0; $k -lt $p.Groupes.Count; $k++) {
        $g = $p.Groupes[$k]; $sid = (Get-ADGroup $g).SID.Value
        $et = if ($k -eq 0) { 'AND' } else { 'OR' }
        "      <FilterGroup bool=`"$et`" not=`"0`" name=`"$NetBIOS\$g`" sid=`"$sid`" userContext=`"1`" primaryGroup=`"0`" localGroup=`"0`"/>"
    }
    $xml += @"
  <Drive clsid="{935D1B74-9CB8-4e3c-9914-7DD559B7A417}" name="${L}:" status="${L}:" image="2" changed="$date" uid="$([guid]::NewGuid().ToString('B').ToUpper())">
    <Properties action="U" thisDrive="SHOW" allDrives="NOCHANGE" userName="" path="\\$FileServer\$($p.Nom)" label="$($p.Nom)" persistent="1" useLetter="1" letter="$L"/>
    <Filters>
$($filtres -join "`r`n")
    </Filters>
  </Drive>

"@
}
$xml += "</Drives>"

$id  = "{" + $gpo.Id.ToString().ToUpper() + "}"
$dir = "\\$($dom.DNSRoot)\SYSVOL\$($dom.DNSRoot)\Policies\$id\User\Preferences\Drives"
New-Item -ItemType Directory -Path $dir -Force | Out-Null
[IO.File]::WriteAllText("$dir\Drives.xml", $xml, (New-Object Text.UTF8Encoding($false)))

# Indique a Windows que cette GPO contient des "lecteurs reseau" + change le numero de version
$ad  = "CN=$id,CN=Policies,CN=System,$DN"
$ext = '[{00000000-0000-0000-0000-000000000000}{2EA1A81B-48E5-45E9-8BB7-A6E3AC170006}][{5794DAFD-BE60-433F-88A2-1A31939AC01F}{2EA1A81B-48E5-45E9-8BB7-A6E3AC170006}]'
$ver = [int](Get-ADObject $ad -Properties versionNumber).versionNumber + 65536
Set-ADObject $ad -Replace @{ gPCUserExtensionNames = $ext; versionNumber = $ver }
$ini = "\\$($dom.DNSRoot)\SYSVOL\$($dom.DNSRoot)\Policies\$id\GPT.INI"
Set-Content $ini -Value @("[General]", "Version=$ver") -Encoding ASCII
Write-Host "[OK] GPO des lecteurs reseau prete"

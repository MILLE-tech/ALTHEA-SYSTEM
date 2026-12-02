# =====================================================================
# 00 - CREATION DES 3 MACHINES VIRTUELLES  (a lancer sur TON PC, pas sur une VM)
#
# CE QUE FAIT CE SCRIPT
#   Cree dans VMware Workstation les 3 machines de l'infra Althea :
#
#     VM VMware  Nom Windows  Systeme          IP finale
#     DC-01      DC1          Windows Server   192.168.10.10  (controleur de domaine, DNS, DHCP)
#     DC-02      DC2          Windows Server   192.168.10.20  (autonome, pas encore controleur)
#     CLIENT     CLIENT       Windows 11       192.168.10.100 (donnee par le DHCP de DC1)
#
#   Les 3 VM sont en mode Host-only (VMnet2), comme dans l'infra de l'equipe.
#   Prerequis : VMnet2 doit etre en 192.168.10.0/24 SANS le DHCP de VMware
#   (voir LISEZ-MOI, etape 0) : c'est DC-01 qui distribue les adresses.
#
# POURQUOI
#   Meme reseau que l'infra de l'equipe : 192.168.10.0/24, domaine corp.althea.test.
#   Le script prepare les machines vides avec l'ISO inseree ; Windows
#   s'installe ensuite normalement (voir LISEZ-MOI.txt).
#
# EXEMPLE
#   .\00-Creer-VMs.ps1 -IsoServer D:\iso\WS2022.iso -IsoClient D:\iso\Win11.iso
#   (ajouter -Demarrer pour allumer DC1 et DC2 tout de suite)
# =====================================================================
param(
    [Parameter(Mandatory)][string]$IsoServer,     # ISO Windows Server 2022
    [Parameter(Mandatory)][string]$IsoClient,     # ISO Windows 11
    [string]$Dossier = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) "Virtual Machines\Althea"),
    [switch]$Demarrer
)
$ErrorActionPreference = 'Stop'

$vmware = Join-Path ${env:ProgramFiles(x86)} "VMware\VMware Workstation"
$vdisk  = Join-Path $vmware "vmware-vdiskmanager.exe"
$vmrun  = Join-Path $vmware "vmrun.exe"
foreach ($f in $vdisk, $vmrun, $IsoServer, $IsoClient) { if (-not (Test-Path $f)) { throw "Introuvable : $f" } }

New-Item -ItemType Directory -Path $Dossier -Force | Out-Null

# --- Verification du reseau Host-only (VMnet2 doit etre en 192.168.10.x) ---
try {
    $h = Get-NetIPAddress -InterfaceAlias "VMware Network Adapter VMnet2" -AddressFamily IPv4 -ErrorAction Stop
    if ($h.IPAddress -notlike "192.168.10.*") { Write-Warning "VMnet2 est en $($h.IPAddress) : le passer en 192.168.10.0/24 (LISEZ-MOI, etape 0)." }
} catch { Write-Warning "Adaptateur VMnet2 introuvable : verifier le reseau Host-only (LISEZ-MOI, etape 0)." }

# --- Les 3 machines ----------------------------------------------------
$VMs = @(
    # RAM : 2 Go = minimum de Windows Server (interface graphique), 4 Go = minimum de Windows 11
    # Total 8 Go ; DC-02 peut rester eteint la plupart du temps -> 6 Go utilises
    @{ Nom = "DC-01";  Os = "windows2019srvnext-64"; Ram = 2048; Disque = "60GB"; Iso = $IsoServer; Client = $false },
    @{ Nom = "DC-02";  Os = "windows2019srvnext-64"; Ram = 2048; Disque = "60GB"; Iso = $IsoServer; Client = $false },
    @{ Nom = "CLIENT"; Os = "windows11-64";          Ram = 4096; Disque = "80GB"; Iso = $IsoClient; Client = $true }
)

foreach ($v in $VMs) {
    $dir = Join-Path $Dossier $v.Nom
    $vmx = Join-Path $dir "$($v.Nom).vmx"
    $vmdk = Join-Path $dir "$($v.Nom).vmdk"
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    if (Test-Path $vmx) { Write-Host "[..] $($v.Nom) existe deja"; continue }

    & $vdisk -c -s $v.Disque -a lsilogic -t 0 $vmdk | Out-Null

    $texte = @"
.encoding = "windows-1252"
config.version = "8"
virtualHW.version = "19"
displayName = "$($v.Nom)"
guestOS = "$($v.Os)"
memsize = "$($v.Ram)"
numvcpus = "2"
pciBridge0.present = "TRUE"
pciBridge0.pciSlotNumber = "17"
pciBridge4.present = "TRUE"
pciBridge4.virtualDev = "pcieRootPort"
pciBridge4.functions = "8"
pciBridge5.present = "TRUE"
pciBridge5.virtualDev = "pcieRootPort"
pciBridge5.functions = "8"
pciBridge6.present = "TRUE"
pciBridge6.virtualDev = "pcieRootPort"
pciBridge6.functions = "8"
pciBridge7.present = "TRUE"
pciBridge7.virtualDev = "pcieRootPort"
pciBridge7.functions = "8"
vmci0.present = "TRUE"
hpet0.present = "TRUE"
sata0.present = "TRUE"
sata0.pciSlotNumber = "36"
sata0:0.present = "TRUE"
sata0:0.fileName = "$($v.Nom).vmdk"
sata0:1.present = "TRUE"
sata0:1.deviceType = "cdrom-image"
sata0:1.fileName = "$($v.Iso)"
sata0:1.startConnected = "TRUE"
ethernet0.present = "TRUE"
ethernet0.pciSlotNumber = "160"
ethernet0.virtualDev = "e1000e"
ethernet0.connectionType = "custom"
ethernet0.vnet = "VMnet2"
ethernet0.addressType = "generated"
ethernet0.startConnected = "TRUE"
usb.present = "TRUE"
usb.pciSlotNumber = "32"
ehci.present = "TRUE"
ehci.pciSlotNumber = "35"
svga.present = "TRUE"
svga.vramSize = "134217728"
tools.syncTime = "FALSE"
scsi0.present = "FALSE"
"@
    if ($v.Client) {
        # Windows 11 : demarrage UEFI + Secure Boot + puce TPM virtuelle
        $texte += "`r`nfirmware = `"efi`"`r`nuefi.secureBoot.enabled = `"TRUE`"`r`nmanagedvm.autoAddVTPM = `"software`""
    }
    Set-Content -Path $vmx -Value $texte -Encoding ASCII
    Write-Host "[OK] VM creee : $vmx"
}

if ($Demarrer) {
    foreach ($n in "DC-01", "DC-02") { & $vmrun -T ws start (Join-Path (Join-Path $Dossier $n) "$n.vmx") }
}
Write-Host "`nTermine. Dans VMware Workstation : Fichier > Ouvrir, puis choisir les 3 fichiers .vmx dans :`n  $Dossier"

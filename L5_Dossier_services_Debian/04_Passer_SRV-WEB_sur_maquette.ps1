# Bascule de la VM STAGE-SRV-WEB du mode NAT (travail a la maison) vers le mode pont (maquette)
# Usage :  .\Passer_SRV-WEB_sur_maquette.ps1            -> mode pont sur la carte Ethernet
#          .\Passer_SRV-WEB_sur_maquette.ps1 -Retour    -> retour en NAT (redirections 8080/8443/2222)
# La VM doit etre ETEINTE (sudo poweroff dans la VM avant).
param([switch]$Retour)

$vb   = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
$vm   = "STAGE-SRV-WEB"
$eth  = "Realtek Gaming 2.5GbE Family Controller"

$etat = ((& $vb showvminfo $vm --machinereadable) -match '^VMState=').Split('=')[1].Trim('"')
if ($etat -ne "poweroff" -and $etat -ne "aborted") {
    Write-Host "La VM est '$etat'. Eteins-la d'abord (sudo poweroff dans la VM)." -ForegroundColor Red
    exit 1
}

if ($Retour) {
    & $vb modifyvm $vm --nic1 nat
    foreach ($r in @("web-http,tcp,127.0.0.1,8080,,80", "web-https,tcp,127.0.0.1,8443,,443", "ssh,tcp,127.0.0.1,2222,,22")) {
        $nom = $r.Split(',')[0]
        & $vb modifyvm $vm --natpf1 delete $nom 2>$null
        & $vb modifyvm $vm --natpf1 $r
    }
    Write-Host "VM repassee en NAT (https://localhost:8443, ssh -p 2222 rawad@127.0.0.1)." -ForegroundColor Green
} else {
    & $vb modifyvm $vm --nic1 bridged --bridgeadapter1 $eth
    Write-Host "VM en mode pont sur : $eth" -ForegroundColor Green
    Write-Host "Branche le cable Ethernet du PC sur le port access VLAN 40 (SW1 Gi1/0/40 ou SW2 Gi1/0/5)."
}

& $vb showvminfo $vm --machinereadable | Select-String '^(nic1|bridgeadapter1|Forwarding)'
& $vb startvm $vm --type gui

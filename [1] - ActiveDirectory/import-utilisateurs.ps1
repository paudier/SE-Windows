# Script import-utilisateurs.ps1
Import-Module ActiveDirectory

$csv = Import-Csv "C:\Users\Administrateur\Documents\utilisateurs.csv" -Delimiter "," -Encoding UTF8
$passwdDefaut = ConvertTo-SecureString "Welcome@2026!" -AsPlainText -Force

$domainDN = "DC=polygraphs,DC=local"
$domainUPN = "polygraphs.local"

$baseOU = "OU=Utilisateurs,OU=PolyGraphs,$domainDN"
$ouGroupes = "OU=Groupes,OU=PolyGraphs,$domainDN"

foreach ($u in $csv) {
    $ouPath = "OU=$($u.Departement),$baseOU"
    $nomAffich = "$($u.Prenom) $($u.Nom)"

    # 1. Création de l'utilisateur s'il n'existe pas déjà
    if (-not (Get-ADUser -Filter "SamAccountName -eq '$($u.Login)'")) {
        $userParams = @{
            Name                  = $nomAffich
            SamAccountName        = $u.Login
            GivenName             = $u.Prenom
            Surname               = $u.Nom
            DisplayName           = $nomAffich
            Title                 = $u.Titre
            Department            = $u.Departement
            UserPrincipalName     = "$($u.Login)@$domainUPN"
            Path                  = $ouPath
            AccountPassword       = $passwdDefaut
            Enabled               = $true
            ChangePasswordAtLogon = $true
            ErrorAction           = "Stop"
        }

        try {
            New-ADUser @userParams
            Write-Host "[OK] $nomAffich ($($u.Login))" -ForegroundColor Green
        } catch {
            Write-Host "[ERR] $($u.Login) : $($_.Exception.Message)" -ForegroundColor Red
        }
    }

    # 2. Affectation au groupe existant (préfixe GRP-)
    $nomGroupe = "GRP-$($u.Departement)"
    try {
        Add-ADGroupMember -Identity $nomGroupe -Members $u.Login -ErrorAction Stop
        Write-Host "[MEMBRE OK] $($u.Login) ajouté à $nomGroupe" -ForegroundColor Cyan
    } catch {
        Write-Host "[MEMBRE ERR] $($u.Login) -> $nomGroupe : $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

# 3. Vérification des membres dans l'OU Groupes
Get-ADGroup -Filter "Name -like 'GRP-*'" -SearchBase $ouGroupes | ForEach-Object {
    Write-Host "`nMembres de $($_.Name) :" -ForegroundColor White
    Get-ADGroupMember -Identity $_ | Select-Object Name, SamAccountName | Format-Table -AutoSize
}

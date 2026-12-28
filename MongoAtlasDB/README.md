# MongoDB Atlas with Terraform

**Infrastructure as Code · AWS · MongoDB Atlas · DevOps**

Dieses eigenständige Praxisprojekt bildet den Lebenszyklus einer verwalteten NoSQL-Datenbank mit Terraform ab: von der Bereitstellung eines MongoDB-Atlas-Clusters über die Absicherung des Zugriffs bis hin zur Datenbankinitialisierung und automatisierten Überprüfung.

Der Schwerpunkt liegt auf reproduzierbarer Infrastruktur, kontrollierten Berechtigungen und sicherer Verwaltung von Zugangsdaten. Die Implementierung ist für eine isolierte Lern- und Testumgebung konzipiert, nicht als produktionsfertige Datenbankplattform.

## Architektur

```mermaid
flowchart LR
    TF["Terraform"] --> API["Atlas Administration API"]
    API --> P["Atlas-Projekt"]
    subgraph A["MongoDB Atlas"]
        P --> C["M0 Replica Set<br/>AWS · Frankfurt"]
        P --> U["DB-Benutzer<br/>readWrite: portfolio_demo"]
        P --> L["IP Access List<br/>Client IPv4 /32"]
    end
    PC["Lokaler Client / mongosh"] -->|"TLS + SCRAM"| C
    U -. "Berechtigung" .-> C
    L -. "Netzwerkzugriff" .-> C
    CI["GitHub Actions"] -->|"Format · Validate · Mock Tests"| TF
```

| Komponente | Aufgabe |
|---|---|
| Terraform | Deklarative Bereitstellung, Änderungsplanung und kontrollierter Rückbau |
| MongoDB Atlas | Verwaltetes M0-Replica-Set auf geteilter AWS-Infrastruktur |
| IP Access List | Zugriff ausschließlich für explizit freigegebene Client-IP-Adressen (/32) |
| DB-Benutzer | SCRAM-Authentifizierung und readWrite auf einer Anwendungsdatenbank innerhalb des erstellten Clusters |
| Bash / mongosh | Wiederholbare Initialisierung und CRUD-Smoke-Test |
| GitHub Actions | Formatprüfung, Schema-Validierung, Terraform-Mock-Tests und JavaScript-Tests ohne Cloud-Deployment |

**Abgrenzung:** Atlas verwaltet die zugrunde liegende Infrastruktur. Dieses Projekt erstellt keine eigenen AWS-EC2-Instanzen oder VPCs. Der Client-Zugang erfolgt über den TLS-gesicherten öffentlichen Atlas-Endpunkt mit IP-Freigabe, nicht über einen Private Endpoint.

## Projektstruktur

```text
MongoAtlasDB/
├── .github/workflows/validate.yml   # CI ohne echte Cloud-Ressourcen
├── .gitignore
├── README.md
└── mongoDBAtlasProj/
    ├── version.tf                   # Terraform- und Provider-Version
    ├── providers.tf                 # Authentifizierung über Umgebungsvariablen
    ├── variables.tf                 # Eingaben und Validierungsregeln
    ├── main.tf                      # Projekt, Cluster, Zugriff und DB-Benutzer
    ├── output.tf                    # Verbindungsinformationen ohne Passwort
    ├── terraform.tfvars.example     # Beispieldaten ohne echte Secrets
    ├── init_db.sh                   # Verbindungsaufbau und Ausführung der Tests
    ├── seed_db.js                   # Idempotente Beispieldaten und CRUD-Test
    └── tests/
        ├── atlas.tftest.hcl         # Terraform-Test mit Mock-Provider
        └── seed_db.test.cjs          # Offline-Tests des JavaScript-Skripts
```

## Voraussetzungen

- Terraform ab 1.11 (Atlas-Provider 2.19.0 ist festgelegt).
- Git, Bash und MongoDB Shell (mongosh).
- Node.js ab 18 für die lokalen JavaScript-Mock-Tests.
- Bestehende MongoDB-Atlas-Organisation mit Berechtigung zur Erstellung eines neuen Projekts und seiner Ressourcen.
- Atlas-Service-Account mit passenden Organisationsrechten (für das isolierte Lab z. B. Organization Owner), alternativ ein berechtigter API-Key.
- Ausgehender Zugriff auf die Atlas-API, MongoDB-Atlas-Datenbank und die Terraform Registry.

Die M0-Klasse ist für dieses Lab fest vorgegeben. Prüfe vor dem Deployment die Verfügbarkeit des Free Tiers in der gewählten Region und die Limits deiner Organisation. Es wird keine bezahlte Clusterklasse automatisch gewählt.

## 1. Konfiguration vorbereiten

```bash
git clone https://github.com/stephanR-dev/MongoAtlasDB.git
cd MongoAtlasDB/mongoDBAtlasProj
cp terraform.tfvars.example terraform.tfvars
```

Passe terraform.tfvars an:

| Variable | Beschreibung |
|---|---|
| atlas_org_id | 24-stellige ID deiner Atlas-Organisation |
| project_name | Name des neu anzulegenden Atlas-Projekts |
| cluster_name | Name des M0-Clusters |
| atlas_region | Atlas-Region, standardmäßig EU_CENTRAL_1 (Frankfurt) |
| allowed_ipv4_cidrs | Öffentliche IPv4-Adresse(n) deiner Clients im /32-Format |
| database_name | Anwendungsdatenbank (Standard: portfolio_demo) |
| database_username | Dedizierter Datenbankbenutzer |
| database_password_version | Rotationszähler, initial 1 |

**Wichtig:** Die Beispiel-IP 203.0.113.42/32 und die Beispiel-Organisations-ID sind Platzhalter. Verwende die öffentliche ausgehende IPv4 deines eigenen Anschlusses oder VPNs, nicht deine lokale LAN-Adresse. Die API-Zugriffsfreigabe des Service-Accounts in Atlas ist davon getrennt.

## 2. Authentifizierung

Die folgenden Eingaben verwenden Bash (bei Zsh zuerst bash starten). Die Secrets werden nicht in Dateien oder der Shell-Historie gespeichert.

**Empfohlen: Atlas Service Account**

```bash
read -r -p "Atlas Client ID: " MONGODB_ATLAS_CLIENT_ID
read -r -s -p "Atlas Client Secret: " MONGODB_ATLAS_CLIENT_SECRET
printf '\n'
export MONGODB_ATLAS_CLIENT_ID MONGODB_ATLAS_CLIENT_SECRET
```

**Alternative: bestehender Atlas API-Key** (nicht zugleich mit Service-Account-Credentials setzen):

```bash
read -r -p "Atlas Public API Key: " MONGODB_ATLAS_PUBLIC_API_KEY
read -r -s -p "Atlas Private API Key: " MONGODB_ATLAS_PRIVATE_API_KEY
printf '\n'
export MONGODB_ATLAS_PUBLIC_API_KEY MONGODB_ATLAS_PRIVATE_API_KEY
```

**Separates Datenbankpasswort**

```bash
read -r -s -p "Neues Datenbankpasswort (mind. 16 Zeichen): " TF_VAR_database_password
printf '\n'
export TF_VAR_database_password
```

Verwende ein zufällig erzeugtes, starkes Passwort aus einem Passwortmanager. Behalte es für den späteren Verbindungs- und Rückbautest bei.

## 3. Prüfen und bereitstellen

Lokal prüfen (ohne Atlas-Ressourcen anzulegen):

```bash
terraform init -backend=false
terraform fmt -recursive
terraform fmt -check -recursive
terraform validate
terraform test
node --test tests/seed_db.test.cjs
```

Terraform init lädt den Provider. Die Mock-Tests ersetzen dessen API-Aufrufe, benötigen aber den installierten Provider. Die erzeugte .terraform.lock.hcl sollte nach erfolgreichem Init eingecheckt werden; **State-Dateien niemals**.

Für einen tatsächlichen Cloud-Test die folgenden Befehle in der eigens vorgesehenen Lab-Umgebung ausführen:

```bash
terraform init
terraform plan
terraform apply
```

Prüfe beide angezeigten Pläne vor einer Bestätigung. Beim erstmaligen Deployment mit genau einem erlaubten Client sind vier Ressourcen vorgesehen: Atlas-Projekt, M0-Cluster, IP-Listeneintrag und DB-Benutzer. Pro weiterer zugelassener IP kommt ein zusätzlicher Listeneintrag hinzu.

Atlas benötigt ggf. mehrere Minuten, bis der Cluster verfügbar ist. Erst nach erfolgreichem Apply:

```bash
terraform output
bash init_db.sh
```

Mongosh fragt das Datenbankpasswort verdeckt ab. Es wird weder an die Kommandozeile übergeben noch in der Verbindungs-URL ausgegeben.

## 4. Initialisierung und Funktionstest

Das Skript seed_db.js arbeitet mit fiktiven Infrastruktur-Datensätzen in einer Collection namens devices. Durch feste IDs und Upserts erzeugen wiederholte Ausführungen keine doppelten Beispieldatensätze.

Der Smoke-Test prüft:

1. Datenbankverbindung (Ping).
2. Initialisierung und Anzahl der drei Beispieldokumente.
3. Erstellung, Lesen, Aktualisieren und Löschen eines temporären Datensatzes.
4. Aufräumen auch bei einem Fehler während des CRUD-Tests.

Erwartete Ausgabe nach einem erfolgreichen Live-Test:

```text
PASS: Atlas connectivity, sample upserts and CRUD smoke test
Sample documents: 3
```

Das Skript schreibt bewusst nur in die für das Lab definierte Anwendungsdatenbank. Die drei Demo-Dokumente bleiben erhalten; der temporäre CRUD-Datensatz wird gelöscht.

## 5. Änderungen und Rückbau

Nach einer Änderung (z. B. neue Client-IP) erneut einen Plan prüfen und anwenden. Für eine Passwortrotation setze ein neues TF_VAR_database_password und erhöhe database_password_version um eins.

Nur für die zu diesem Lab gehörenden Ressourcen:

```bash
terraform plan -destroy
terraform destroy
```

**Achtung:** Der Rückbau löscht auch den Lab-Cluster und dessen Daten. Prüfe die Zielorganisation und den Destroy-Plan. Niemals für produktive Daten einsetzen.

Entferne danach die Secrets aus der Shell:

```bash
unset TF_VAR_database_password
unset MONGODB_ATLAS_CLIENT_ID MONGODB_ATLAS_CLIENT_SECRET
unset MONGODB_ATLAS_PUBLIC_API_KEY MONGODB_ATLAS_PRIVATE_API_KEY
```

## Sicherheit und CI

- Secrets werden über Umgebungsvariablen bzw. die interaktive Passwortabfrage bereitgestellt.
- Der Datenbankbenutzer verwendet das Write-only-Attribut password_wo mit einer ephemeren Terraform-Variable. Die Passwortversion erlaubt gezielte Rotation; das Passwort selbst soll nicht in Plan oder State persistiert werden.
- Terraform State kann dennoch vertrauliche Infrastrukturinformationen enthalten; lokal schützen und für Team- oder Produktionsumgebungen ein gesichertes Remote Backend mit Zugriffskontrolle/Locking verwenden.
- Keine IP-Freigabe für 0.0.0.0/0; die Validierung erlaubt nur einzelne IPv4-Adressen im /32-Format.
- CI besitzt ausschließlich lesenden Repository-Zugriff. Kein Apply, keine Atlas-Credentials, keine echten Cloud-Ressourcen.
- M0 ist eine Testklasse mit Einschränkungen; produktive Backups, private Anbindung, Monitoring und Verfügbarkeitskonzepte sind nicht Teil dieses Labs.

## Prüfstatus

| Prüfung | Status |
|---|---|
| Bash- und JavaScript-Syntax | Lokal geprüft |
| Shell-Aufruf und URI-Sicherheitsprüfung | Mit simulierten Terraform- und mongosh-Befehlen geprüft |
| Terraform-Referenzen und CI-YAML | Statisch geprüft |
| Wiederholbare Datenbankinitialisierung und CRUD-Logik | Vier Offline-Tests mit simulierten DB-Aufrufen bestanden |
| Terraform-Provider-Schema, Format und Mock-Pläne | CI konfiguriert; Ausführung nach Push erforderlich |
| Echtes Atlas-Deployment und Datenbankzugriff | Noch nicht durchgeführt |

Die Offline-Tests sind kein Ersatz für einen erfolgreichen Terraform-Apply und einen Verbindungstest gegen das echte Atlas-Cluster.

## Dokumentation

- [MongoDB Atlas Terraform Provider](https://registry.terraform.io/providers/mongodb/mongodbatlas/2.19.0/docs)
- [Provider-Konfiguration und Authentifizierung](https://registry.terraform.io/providers/mongodb/mongodbatlas/latest/docs/guides/provider-configuration)
- [Atlas-Cluster-Ressource](https://registry.terraform.io/providers/mongodb/mongodbatlas/latest/docs/resources/advanced_cluster)
- [Terraform Mock Provider](https://developer.hashicorp.com/terraform/language/tests/mocking)
- [Atlas Free Cluster Limits](https://www.mongodb.com/docs/atlas/reference/free-shared-limitations/)
- [MongoDB Shell](https://www.mongodb.com/docs/mongodb-shell/)

**Autor:** Stephan Rösner | Eigenständiges IT-Praxisprojekt

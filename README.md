# MongoDB Atlas – Infrastructure as Code mit Terraform

Ein eigenständiges Cloud-Infrastrukturprojekt zur deklarativen Bereitstellung und Verwaltung einer MongoDB-Atlas-Umgebung mit Terraform. Im Mittelpunkt stehen reproduzierbare Infrastruktur, kontrollierte Zugriffsrechte und die sichere Übergabe von Zugangsdaten.

> **Projektstatus:** Das öffentliche Repository enthält derzeit das Terraform-Grundgerüst einschließlich Provider- und Variablenkonfiguration. Die eigentliche Ressourcenbereitstellung, Outputs und Datenbankinitialisierung müssen noch ergänzt werden. Ein erfolgreiches Cloud-Deployment ist mit diesem Stand nicht nachgewiesen.

## Zielarchitektur

```mermaid
flowchart LR
    A["Terraform"] --> B["MongoDB Atlas API"]
    B --> C["Atlas-Projekt"]
    C --> D["MongoDB-Cluster"]
    C --> E["Datenbankbenutzer"]
    C --> F["IP Access List"]
    G["MongoDB Client / mongosh"] --> D
```

Die Zielarchitektur umfasst:

- Bereitstellung eines Atlas-Projekts und eines verwalteten MongoDB-Clusters.
- Definition eines Datenbankbenutzers und dessen Berechtigungen.
- Beschränkung eingehender Datenbankverbindungen über eine IP Access List.
- Ausgabe der für den Datenbankzugriff benötigten, nicht geheimen Verbindungsinformationen.
- Initialisierung und Überprüfung der Datenbank über die MongoDB Shell.

Die genannten Ressourcen beschreiben den geplanten Ausbau; die entsprechenden Terraform-Ressourcen sind im aktuellen Commit noch nicht enthalten.

## Technologie-Stack

| Technologie | Einsatz |
|---|---|
| Terraform (>= 1.4.0) | Infrastructure as Code |
| MongoDB Atlas Provider (~> 1.20) | Anbindung der Atlas-API |
| MongoDB Atlas | Verwaltete NoSQL-Datenbank (Zielumgebung) |
| Bash / mongosh | Geplante Datenbankinitialisierung und Verbindungstests |

## Repository-Struktur

```text
MongoAtlasDB/
├── .gitignore
├── README.md
└── mongoDBAtlasProj/
    ├── version.tf      # Terraform- und Provider-Versionen
    ├── providers.tf    # MongoDB-Atlas-Provider-Konfiguration
    ├── variables.tf    # Sensible Variablen für Atlas-API-Schlüssel
    ├── main.tf         # Geplante Infrastrukturressourcen (noch leer)
    ├── output.tf       # Geplante Outputs (noch leer)
    └── init_db.sh      # Geplantes Initialisierungsskript (noch leer)
```

## Lokale Prüfung

Voraussetzungen: Git, Terraform ab Version 1.4.0 und Internetzugang zum Terraform Registry.

```bash
git clone https://github.com/stephanR-dev/MongoAtlasDB.git
cd MongoAtlasDB/mongoDBAtlasProj

terraform init -backend=false
terraform fmt -check
terraform validate
```

Diese Befehle prüfen das Terraform-Grundgerüst, nicht die erfolgreiche Bereitstellung des Datenbankdienstes. Aktuell definiert `main.tf` keine Ressourcen.

### Zugangsdaten

Der konfigurierte Provider erwartet die sensitiven Terraform-Variablen `mongodbatlas_public_key` und `mongodbatlas_private_key`. Für einen späteren authentifizierten Plan können diese über entsprechende Umgebungsvariablen bereitgestellt werden:

```bash
read -rsp "Atlas Public Key: " TF_VAR_mongodbatlas_public_key
printf '\n'
read -rsp "Atlas Private Key: " TF_VAR_mongodbatlas_private_key
printf '\n'
export TF_VAR_mongodbatlas_public_key TF_VAR_mongodbatlas_private_key
```

API-Schlüssel, Zugangsdaten und Terraform-State gehören nicht in das öffentliche Repository. Die vorhandene `.gitignore` schließt unter anderem lokale State- und Variablendateien aus. Für eine CI-Umgebung sollten Zugangsdaten als geschützte Secrets hinterlegt werden.

## Nächste Schritte und Abnahmekriterien

- [ ] Projekt, Cluster, DB-Benutzer und IP Access List in `main.tf` definieren.
- [ ] Verbindungsausgaben in `output.tf` ergänzen, ohne Passwörter offenzulegen.
- [ ] Initialisierung und einen wiederholbaren Verbindungstest mit `mongosh` implementieren.
- [ ] Terraform-Konfiguration erfolgreich validieren und einen Plan mit den erwarteten Ressourcen überprüfen.
- [ ] In einer isolierten Atlas-Testumgebung Bereitstellung und Datenbankzugriff testen.
- [ ] Testdaten schreiben, lesen und Ressourcen anschließend kontrolliert entfernen.

Ein späteres `terraform apply` kann kostenpflichtige Cloud-Ressourcen erzeugen. Vor der Bereitstellung sind der Plan, mögliche Kosten und die Zielumgebung zu prüfen. Nach einem Test kann die eigens dafür eingerichtete Infrastruktur nach Kontrolle des Destroy-Plans wieder entfernt werden.

## Kompetenzschwerpunkte

- Infrastructure as Code und deklarative Cloud-Konfiguration
- Terraform-Provider und Versionsmanagement
- Umgang mit sensiblen Konfigurationsvariablen
- Planung von Datenbankzugriffen und Ressourcen-Lebenszyklen

**Autor:** Stephan Rösner

# Save Tasks in RDS AWS

Application de gestion de tâches exposée sous la forme d'une API REST Java/Spring Boot. Le dépôt contient également une configuration Docker Compose pour PostgreSQL en local et des fichiers Terraform pour créer une infrastructure AWS comprenant un VPC, une instance EC2 et une base de données Amazon RDS PostgreSQL privée.

> **État du projet :** Terraform décrit la création de l'infrastructure, mais le dépôt ne contient pas de procédure de déploiement de l'application sur EC2 (ni de configuration Ansible). La création des ressources AWS ne suffit donc pas, à elle seule, à publier l'API.

## Sommaire

- [Fonctionnalités](#fonctionnalités)
- [Technologies](#technologies)
- [Architecture](#architecture)
- [Prérequis](#prérequis)
- [Démarrage local](#démarrage-local)
- [Configuration](#configuration)
- [API REST](#api-rest)
- [Modèle de tâche](#modèle-de-tâche)
- [Tests et packaging](#tests-et-packaging)
- [Infrastructure AWS avec Terraform](#infrastructure-aws-avec-terraform)
- [Sécurité et limites connues](#sécurité-et-limites-connues)
- [Structure du projet](#structure-du-projet)

## Fonctionnalités

- Créer, consulter, modifier et supprimer des tâches.
- Enregistrer les tâches dans PostgreSQL avec Spring Data JPA.
- Représenter les tâches avec un statut, une priorité et une échéance facultative.
- Fournir des profils de configuration distincts pour le développement local et la production.
- Décrire une infrastructure AWS avec un serveur EC2 et une base Amazon RDS PostgreSQL non publique.

## Technologies

| Composant | Technologie |
|---|---|
| Langage | Java 17 |
| Framework | Spring Boot 4.1.0 |
| API | Spring Web MVC |
| Accès aux données | Spring Data JPA / Hibernate |
| Validation | Jakarta Bean Validation |
| Base locale et cible | PostgreSQL |
| Base embarquée disponible | H2 |
| Infrastructure | Terraform, fournisseur AWS |
| Environnement local | Docker Compose |

## Architecture

```text
Client HTTP
    |
    v
TaskController (/api/v1/tasks)
    |
    v
TaskServiceImpl
    |
    v
TaskRepository (Spring Data JPA)
    |
    v
PostgreSQL
```

Le dossier `terraform/` décrit les ressources AWS suivantes :

- un VPC avec des sous-réseaux publics et privés ;
- une passerelle Internet et une table de routage pour les sous-réseaux publics ;
- une instance EC2 dans un sous-réseau public ;
- un groupe de sous-réseaux et une instance RDS PostgreSQL dans les sous-réseaux privés ;
- des groupes de sécurité qui limitent l'accès à RDS au groupe de sécurité de l'instance EC2.

L'instance RDS est configurée comme non accessible publiquement (`publicly_accessible = false`). L'application doit donc s'exécuter dans le réseau AWS autorisé pour se connecter à cette base.

## Prérequis

Pour exécuter l'application localement :

- JDK 17 ou supérieur ;
- Docker et Docker Compose, si PostgreSQL est lancé avec le fichier Compose fourni.

Pour créer l'infrastructure AWS :

- Terraform compatible avec les versions de fournisseurs verrouillées dans `terraform/.terraform.lock.hcl` ;
- des identifiants AWS configurés pour le fournisseur Terraform ;
- une paire de clés EC2 existante dans la région AWS sélectionnée ;
- une AMI valide dans cette région.

## Démarrage local

### 1. Configurer PostgreSQL

À la racine du dépôt, créer un fichier `.env` (il est ignoré par Git) :

```dotenv
POSTGRES_DB=tasksdb
DB_USERNAME=postgres
DB_PASSWORD=postgres
```

Les valeurs ci-dessus sont adaptées à un environnement local uniquement. Démarrer PostgreSQL :

```bash
docker compose up -d db
```

Le port `5439` de la machine est redirigé vers le port PostgreSQL `5432` du conteneur. Vérifier que le conteneur est prêt avant de lancer l'API.

### 2. Lancer l'API

Depuis la racine du projet :

```bash
./mvnw spring-boot:run
```

L'API est alors accessible sur `http://localhost:8080`. Sous Windows, utiliser `mvnw.cmd` à la place de `./mvnw`.

Pour arrêter la base locale :

```bash
docker compose down
```

Pour supprimer également le volume Docker nommé, utiliser `docker compose down -v`. Cette commande supprime le volume ; voir les limites connues ci-dessous concernant son chemin de montage.

## Configuration

La configuration de développement se trouve dans `src/main/resources/application.yaml` :

| Variable | Valeur par défaut | Description |
|---|---|---|
| `DB_URL` | `jdbc:postgresql://localhost:5439/tasksdb` | URL JDBC de la base |
| `DB_USERNAME` | `postgres` | Utilisateur PostgreSQL |
| `DB_PASSWORD` | `postgres` | Mot de passe PostgreSQL |

Les variables peuvent être exportées dans l'environnement avant de démarrer l'application. Les valeurs par défaut facilitent le lancement local avec le fichier Compose.

Le fichier `application-prod.yaml` attend les mêmes variables `DB_URL`, `DB_USERNAME` et `DB_PASSWORD` sans valeur de repli. Il utilise également `ddl-auto: validate`, ce qui vérifie le schéma au démarrage sans le créer ni le mettre à jour. Pour sélectionner ce profil :

```bash
SPRING_PROFILES_ACTIVE=prod ./mvnw spring-boot:run
```

En production, fournir les secrets via un gestionnaire de secrets ou la configuration sécurisée de l'environnement d'exécution ; ne pas les inscrire dans le dépôt.

> Le nom de base PostgreSQL par défaut de l'application locale est `tasksdb`, tandis que celui défini par défaut dans Terraform est `taskdb`. Pour connecter l'application à la RDS créée par Terraform, renseigner explicitement une URL `DB_URL` utilisant le nom réellement provisionné, ainsi que les bons identifiants.

## API REST

Préfixe de toutes les routes : `/api/v1/tasks`.

| Méthode | Route | Description | Réponse implémentée |
|---|---|---|---|
| `GET` | `/api/v1/tasks` | Récupère toutes les tâches | `200 OK`, liste de `TaskResponseDTO` |
| `GET` | `/api/v1/tasks/{id}` | Récupère une tâche par son identifiant | `200 OK`, résultat de type `Optional<Task>` ; aucune conversion explicite en `404` si l'identifiant est absent |
| `POST` | `/api/v1/tasks` | Crée une tâche | `201 Created`, sans corps de réponse |
| `PUT` | `/api/v1/tasks/{id}` | Remplace les champs modifiables d'une tâche | `200 OK`, sans corps de réponse |
| `DELETE` | `/api/v1/tasks/{id}` | Supprime une tâche | Pas de corps de réponse explicite |

### Exemples

Créer une tâche :

```bash
curl -i -X POST http://localhost:8080/api/v1/tasks \
  -H 'Content-Type: application/json' \
  -d '{
    "title": "Préparer le déploiement",
    "description": "Vérifier la configuration de la base de données",
    "status": "TODO",
    "priority": "HIGH",
    "dueDate": "2026-12-15"
  }'
```

Lister les tâches :

```bash
curl http://localhost:8080/api/v1/tasks
```

Consulter une tâche :

```bash
curl http://localhost:8080/api/v1/tasks/1
```

Modifier une tâche :

```bash
curl -i -X PUT http://localhost:8080/api/v1/tasks/1 \
  -H 'Content-Type: application/json' \
  -d '{
    "title": "Préparer le déploiement AWS",
    "description": "Vérifier la connexion à RDS",
    "status": "IN_PROGRESS",
    "priority": "MEDIUM",
    "dueDate": "2026-12-20"
  }'
```

Supprimer une tâche :

```bash
curl -i -X DELETE http://localhost:8080/api/v1/tasks/1
```

Les dates utilisent le format ISO `YYYY-MM-DD`. Les valeurs des énumérations sont sensibles à la casse. Une tâche non trouvée lors d'une modification déclenche une réponse `404` au format d'erreur décrit ci-dessous.

### Format d'erreur

Les erreurs traitées par `GlobalExceptionHandler` sont renvoyées avec les champs suivants :

```json
{
  "status": 404,
  "message": "Tâche non trouvée avec l'ID : 1",
  "timestamp": "2026-11-01T12:00:00"
}
```

Les exceptions non spécifiquement traitées sont converties en réponse `500 Internal Server Error` avec un message générique.

## Modèle de tâche

| Champ | Type | Détails |
|---|---|---|
| `id` | `Long` | Identifiant généré par la base |
| `title` | `String` | Titre, limité à 255 caractères dans l'entité |
| `description` | `String` | Description facultative |
| `status` | `TaskStatus` | `TODO`, `IN_PROGRESS` ou `DONE` ; valeur initiale `TODO` |
| `priority` | `TaskPriority` | `LOW`, `MEDIUM` ou `HIGH` ; valeur initiale `MEDIUM` |
| `dueDate` | `LocalDate` | Échéance facultative, au format `YYYY-MM-DD` |
| `createdAt` | `LocalDateTime` | Date de création générée automatiquement |
| `updatedAt` | `LocalDateTime` | Date de dernière mise à jour générée automatiquement |

## Tests et packaging

Exécuter les tests :

```bash
./mvnw test
```

Construire le projet :

```bash
./mvnw clean package
```

Le JAR exécutable est produit dans `target/`. Pour le lancer directement :

```bash
java -jar target/todo_list-0.0.1-SNAPSHOT.jar
```

## Infrastructure AWS avec Terraform

Les fichiers Terraform se trouvent dans `terraform/`. Les variables principales et leurs valeurs par défaut sont définies dans `terraform/variable.tf` : région `us-east-1`, CIDR du VPC `10.0.0.0/16`, PostgreSQL 16, stockage RDS initial de 20 Go et classe d'instance `db.t4g.micro`.

Le mot de passe RDS (`db_password`) n'a pas de valeur par défaut et est sensible. Créer un fichier local `terraform/terraform.tfvars` — ignoré par Git — par exemple :

```hcl
db_password = "REMPLACER_PAR_UN_SECRET"
key_name    = "nom-de-votre-paire-de-cles-ec2"
```

Ne pas utiliser cet exemple de mot de passe en environnement réel. Le nom de clé doit correspondre à une paire déjà créée dans AWS. Vérifier également que l'AMI définie dans les variables est disponible et appropriée pour la région choisie.

Initialiser et examiner le plan :

```bash
cd terraform
terraform init
terraform plan
```

Après vérification du plan et des coûts associés, créer les ressources avec :

```bash
terraform apply
```

Supprimer les ressources créées avec Terraform lorsqu'elles ne sont plus nécessaires :

```bash
terraform destroy
```

Le plan Terraform contient un `local_file` qui écrit un inventaire dans `ansible/inventory.ini`. Le dossier `ansible/` n'étant pas fourni dans ce dépôt, le créer avant l'exécution de Terraform si ce fichier doit être généré. L'inventaire contient des informations d'accès à l'infrastructure : le garder privé.

## Sécurité et limites connues

- Les valeurs d'identifiants présentes par défaut dans la configuration locale sont réservées au développement et doivent être remplacées hors de celui-ci.
- Le volume Compose est monté sur `/var/lib/postgres/data`, alors que l'image officielle PostgreSQL utilise normalement `/var/lib/postgresql/data` comme répertoire de données. Vérifier et corriger le chemin de montage avant de compter sur la persistance des données après la recréation du conteneur.
- Le groupe de sécurité EC2 autorise actuellement SSH (`22`) depuis `0.0.0.0/0`. Restreindre cette règle à une adresse IP ou à un réseau d'administration avant tout déploiement réel.
- Le groupe de sécurité EC2 autorise le port `80`, mais l'application Spring Boot écoute par défaut sur `8080`. Le dépôt ne fournit pas de proxy inverse, de configuration de port alternative, ni de déploiement applicatif automatisé.
- Le mot de passe RDS peut se retrouver dans l'état Terraform. Protéger cet état, limiter son accès et éviter de transmettre des secrets en ligne de commande ou de les versionner.
- Les fichiers Terraform ne configurent pas de sauvegarde finale RDS (`skip_final_snapshot = true`). Adapter ce choix avant de stocker des données importantes.
- `application-prod.yaml` valide le schéma existant, mais aucun outil de migration de schéma n'est configuré dans le projet.
- Les annotations de validation présentes dans `TaskRequestDTO` ne sont pas explicitement activées par `@Valid` dans les routes du contrôleur.
- La route de suppression délègue directement la suppression au dépôt, sans vérification applicative explicite de l'existence de la tâche.

## Structure du projet

```text
.
├── src/
│   ├── main/
│   │   ├── java/tech/jason/todo_list/
│   │   │   ├── controller/       # Routes REST
│   │   │   ├── dto/              # Objets d'entrée et de sortie
│   │   │   ├── entity/           # Entité et énumérations
│   │   │   ├── exception/        # Gestion des erreurs API
│   │   │   ├── repository/       # Accès aux données
│   │   │   └── service/          # Logique métier
│   │   └── resources/            # Configurations Spring
│   └── test/                     # Tests automatisés
├── terraform/                    # Infrastructure AWS
├── docker-compose.yaml           # PostgreSQL local
├── pom.xml                       # Dépendances et build Maven
└── mvnw                          # Maven Wrapper
```

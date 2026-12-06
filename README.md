# TP6 DevOps : déploiement continu de FastAPI sur OpenShift

**Achiban Aya · ENSAM Casablanca · IAGI3**

## Déploiement et preuves

- [Application FastAPI en HTTPS](https://fastapi-route-kanbah519-dev.apps.rm3.7wse.p1.openshiftapps.com) · [Swagger](https://fastapi-route-kanbah519-dev.apps.rm3.7wse.p1.openshiftapps.com/docs) · [OpenAPI](https://fastapi-route-kanbah519-dev.apps.rm3.7wse.p1.openshiftapps.com/openapi.json).
- [CI : quatre jobs réussis](https://github.com/ashAya758jv/python-fastapi-app/actions/runs/47676236061) · [CD : trois jobs réussis](https://github.com/ashAya758jv/python-fastapi-app/actions/runs/47676308661) · [Docker Hub](https://hub.docker.com/r/achibanaya/fastapi-app).
- [Perte du state local](https://github.com/ashAya758jv/python-fastapi-app/actions/runs/47671172416/attempts/3) · [backend Kubernetes](https://github.com/ashAya758jv/python-fastapi-app/actions/runs/47672401319) · [plan No changes et premier rollout](https://github.com/ashAya758jv/python-fastapi-app/actions/runs/47672753872).
- [CI volontairement rouge](https://github.com/ashAya758jv/python-fastapi-app/actions/runs/47673940096) · [CD ignoré](https://github.com/ashAya758jv/python-fastapi-app/actions/runs/47673999305) · [modification de ConfigMap](https://github.com/ashAya758jv/python-fastapi-app/actions/runs/47674389307).
- [Échec contrôlé et retour arrière manuel](https://github.com/ashAya758jv/python-fastapi-app/actions/runs/47674742443) · [échec contrôlé et retour arrière automatique](https://github.com/ashAya758jv/python-fastapi-app/actions/runs/47675871728).

L’application est déployée dans le Sandbox gratuit de Red Hat. L’URL dépend de la disponibilité du Sandbox et les credentials du cluster doivent être renouvelés à leur expiration. Aucun secret ni fichier d’état Terraform n’est publié.

Ce projet poursuit le fork FastAPI du TP5. Le TP6 vise à déployer une API FastAPI dans un projet OpenShift Developer Sandbox existant, sans créer de namespace et sans service payant.

## Architecture

```text
push main ──> CI ──> Python (lint + tests) ──> construction Docker sans push
               ├──> Terraform fmt + validate
               └──> validation Kubernetes/OpenShift

CI réussie sur un push main ──> CD : image Docker Hub (SHA + latest)
                                  ──> Terraform (ConfigMap)
                                  ──> OpenShift (Deployment + Service + Route)
                                  ──> Rollout + Smoke Tests HTTPS
Navigateur ──> Route TLS edge ──> Service ClusterIP ──> pods non-root
Terraform ──> Secret d'état Kubernetes + Lease de verrouillage
```

## Exécuter localement

```sh
python -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt -r requirements-dev.txt
python -m pytest -q
docker build -t fastapi-app:local .
docker run --rm -p 8000:8000 -e APP_NAME=api-aya fastapi-app:local
```

| URL | Résultat attendu dans la version finale |
| --- | --- |
| `/` | `{"message":"Bonjour de Aya - version 2"}` |
| `/health` | `{"ok":true}` ; sondes du Deployment |
| `/docs` | Swagger UI |
| `/medicine` | `{"ok":false}`, exemple pédagogique du support |
| `/openapi.json` | Titre `api-aya` sur OpenShift |

## Configuration de production

Dans le fork, créer l'Environment GitHub `production` et ses secrets d'environnement `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`, `KUBECONFIG_CONTENT`. Définir la variable **de dépôt** `OPENSHIFT_NAMESPACE`. Le namespace doit déjà exister. L'image Docker Hub `fastapi-app` doit être publique. Le kubeconfig est un secret : ne jamais l'afficher, le joindre ou le committer. L'état Terraform reste dans un Secret Kubernetes, et aucun contenu de ce Secret ne doit être capturé.

## Déroulement et preuves

Les essais sur le cluster demandent des pushes successifs, avec vérification de la conclusion du workflow entre eux. Un push du seul dernier commit ne rejoue pas les expériences. Les liens CI/CD, Docker Hub et HTTPS doivent être relevés après un run réel et validés séparément.

## Choix techniques

- Les trois jobs CD récupèrent le SHA exact validé. Seul un push réussi vers `main` sur ce fork peut utiliser les secrets de production ; un SHA dépassé ne publie rien.
- `pytest` échoue si aucun test n'est collecté ; le test de la racine protège bien le scénario 8A. Les constructions utilisent Python 3.13, comme l'image.
- Le kubeconfig est posé avant `terraform init`, le namespace est fourni à Terraform et à kubectl, et la chaîne TLS du cluster reste vérifiée.
- Le plan enregistré est appliqué en mode non interactif ; le passer à `apply` vaut déjà approbation, inutile d'ajouter `-auto-approve`.
- Une seule application du Deployment utilise le tag SHA. Le fichier versionné ne contient pas d'identifiant Docker Hub et le rollback ne dépend pas du tag mutable `latest`.
- Les sondes utilisent `/health` (JSON), pas `/docs` (HTML). La Route cible le port de Service nommé `http`. Le schéma local contrôle les champs Route utilisés ici ; c'est l'API OpenShift qui fait la validation finale.

## Résultats des expériences

| Partie | Résultat observé |
| --- | --- |
| Persistance Terraform | La relance avec state local échoue sur la ConfigMap existante. Avec le backend Kubernetes, deux runs indépendants affichent `No changes`. |
| CI volontairement rouge | L'ancien message est resté en ligne ; les jobs CD ont été ignorés. |
| Avant/après la correction | Révision 4 (`b818d2c`) : `the server is now active`. Révision 5 (`9f1e253`) : `Bonjour de Aya - version 2`. |
| ConfigMap | Un seul changement Terraform ; le schéma OpenAPI affiche le titre `api-aya`. |
| Panne et rollback | `app.mainn` fait échouer le démarrage du nouveau pod. Les anciens pods restent disponibles ; les retours arrière manuel puis automatique réussissent. |
| Restauration | Le Dockerfile rétablit `app.main:app`. Le CD a déployé la version saine avec deux pods prêts. |

## Réponses Q1 à Q21

<details>
<summary>Afficher les réponses</summary>

- **Q1.** Le cluster kind disparaît à la fin du job. Il ne permet pas de retrouver la même application, son historique et une URL publique stable après le push suivant.
- **Q2.** Le kubeconfig donne accès au cluster et doit rester chiffré dans un secret de production. Une variable GitHub sert aux réglages non sensibles, comme le namespace.
- **Q3.** Les dépendances changent moins souvent que le code. Les copier d’abord permet de réutiliser la couche Docker qui les installe.
- **Q4.** Un utilisateur non-root limite les privilèges du processus. OpenShift applique des règles strictes et peut attribuer un UID non-root à l’exécution.
- **Q5.** k8s-validate arrête le manifeste invalide. Corriger avant d’atteindre le cluster évite un déploiement partiel ou refusé.
- **Q6.** head_sha fixe exactement le commit testé par la CI. Sinon, un push concurrent pourrait faire déployer une autre révision.
- **Q7.** Le tag SHA identifie le contenu lié à un commit et permet un retour arrière reproductible. latest est mutable et sert surtout de repère.
- **Q8.** Une étape identifiée par id écrit dans $GITHUB_OUTPUT. Le job expose cette valeur dans outputs et un job dépendant la lit via needs.
- **Q9.** validate vérifie la configuration avec le schéma du provider, sans cluster. plan lit l’état et compare les ressources au cluster pour estimer les changements.
- **Q10.** Le pipeline n’a pas de confirmation interactive. Un plan enregistré avec -out peut être appliqué directement : fournir le fichier vaut déjà approbation.
- **Q11.** Un nouveau runner ne retrouve pas le state local. Terraform tente alors de créer une ConfigMap déjà présente ; le state relie les ressources déclarées aux objets réels.
- **Q12.** Le state est dans un Secret Kubernetes, avec verrouillage par Lease. Il peut contenir des valeurs sensibles et ne doit pas entrer dans l’historique Git.
- **Q13.** readiness détermine si le pod reçoit du trafic ; liveness détecte quand le processus doit redémarrer. C’est readiness qui écarte un pod non prêt.
- **Q14.** maxUnavailable: 0 conserve le nombre de réplicas disponibles pendant le rollout normal. L’ancien pod reste tant qu’un nouveau n’est pas prêt.
- **Q15.** Le job de déploiement doit déclarer docker-build-push comme dépendance directe pour lire son output image_tag via needs.
- **Q16.** Le Service donne une adresse stable interne aux pods. La Route publie le Service depuis l’extérieur, avec un nom d’hôte et éventuellement TLS.
- **Q17.** Dans l’expérience prévue, la Route sans TLS accepte le HTTP, mais le routeur ne peut pas acheminer une requête HTTPS vers ce Service.
- **Q18.** workflow_run lance le CD quand la CI se termine, quelle que soit sa conclusion. Le if qui exige conclusion == 'success' ignore ses jobs si elle échoue.
- **Q19.** Les variables d’environnement sont injectées au démarrage du pod. Un pod déjà démarré ne relit pas la ConfigMap injectée par envFrom.
- **Q20.** rollout status rend un code non nul au bout du délai. Les nouveaux pods non prêts sont exclus du Service et les anciens continuent à répondre.
- **Q21.** rollout undo ne change que le cluster. Un git revert suivi d’un push corrige la source de vérité et évite de redéployer le défaut.

</details>

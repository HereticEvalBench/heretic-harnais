# heretic-harnais

Publication de l'image conteneur du harnais gelé de Heretic
Eval Bench (gel v2.2) sur le GitHub Container Registry :

- `ghcr.io/hereticevalbench/harnais:v2.2`
- `ghcr.io/hereticevalbench/harnais:latest`

Cette image est celle que les pods RunPod de la plateforme
tireront le jour de la bascule (constante `IMAGE_HARNAIS` de
`plateforme/plateforme/calcul/fournisseur_runpod.py`). En
attendant, la production roule en mode amorce : le pod part de
`ubuntu:24.04`, télécharge le paquet du harnais et en vérifie
l'empreinte avant de le lancer. Les deux modes livrent le même
harnais ; seul le mode de livraison change.

## Pourquoi le contenu lourd n'est pas dans ce dépôt

Le paquet du harnais pèse 920 092 688 octets : binaires
officiels llama.cpp (build b12992) et leurs bibliothèques
CUDA, code du banc gelé v2.2 copié tel quel du gel, roues
python de `datasets` et de sa clôture, sources du harnais
distant (`point_entree.py`, `proxy_juge.py`,
`serveur_resultats.py`) et manifeste d'empreintes. Un dépôt
git n'est pas fait pour porter un tel artefact, et le
dupliquer ici créerait une seconde source de vérité qui
dériverait du paquet prouvé.

Le `Dockerfile` télécharge donc, au moment du build, le
paquet publié sur notre propre serveur
(`https://app.hereticeval.com/harnais/harnais-v2.2.tar.gz`) et
vérifie son empreinte SHA-256 :

```
000e887de219b63d97fe830812b46a7e98590346ec5f7f506c6fcfd36aa94180
```

C'est exactement l'empreinte que la plateforme épingle dans
`plateforme/plateforme/calcul/harnais_dist.py` (module
régénéré par `construire_paquet.sh` à chaque construction du
paquet) et que l'amorce du pod vérifie en production depuis
le 15 décembre 2026. Si l'empreinte ne correspond pas, le
build échoue ; aucune image ne peut être publiée avec un
contenu différent du paquet désigné.

L'arbre extrait dans l'image (`/opt/harnais`, dossier racine
`harnais/` du paquet aplani à l'extraction) est le même que
celui du `Dockerfile` d'origine livré avec les sources du
harnais, qui copiait le même arbre assemblé : mêmes paquets
système (`python3`, `python3-venv`, `curl`, `ca-certificates`,
`libgomp1` sur `ubuntu:24.04`), même point d'entrée
(`python3 /opt/harnais/point_entree.py`), même port (8090).

## Publication

Le workflow `.github/workflows/publish-image.yml` construit
et publie l'image à chaque poussée sur `main`, et sur
déclenchement manuel (onglet Actions). Aucun compte ni
secret nouveau : la connexion à GHCR utilise le jeton
intégré `GITHUB_TOKEN` du workflow, avec la permission
`packages: write` déclarée dans le workflow. La dernière
étape du workflow tire l'image publiée et vérifie que les
binaires et le point d'entrée sont en place.

## Après la première publication (étapes manuelles)

1. **Passer le paquet GHCR en visibilité publique.** Un
   paquet nouvellement publié par `GITHUB_TOKEN` naît
   privé ; or l'adaptateur RunPod de la plateforme demande
   l'image sans identifiants de registre. Dans les réglages
   du paquet `harnais` de l'organisation (onglet Packages,
   Package settings, Change visibility), choisir **Public**.
   Le contenu est de toute façon déjà public : le même
   paquet est servi ouvertement par notre serveur, et il ne
   contient que des artefacts publics.
2. Vérifier que les étiquettes `v2.2` et `latest` sont
   présentes sur le paquet.
3. Côté plateforme, la constante `IMAGE_HARNAIS` pointe
   déjà vers `ghcr.io/hereticevalbench/harnais:v2.2`
   (modification préparée le 15 décembre 2026, non
   déployée). La bascule effective (faire passer cette
   image au fournisseur dans le chemin de production) ne se
   fera qu'après une nouvelle preuve réelle complète sur
   l'image publiée, comme pour le mode amorce.

## Mettre à jour le harnais (futur gel)

1. Reconstruire le paquet avec `construire_paquet.sh` (dans
   `plateforme/plateforme/calcul/harnais/`), le publier sur
   le serveur à la nouvelle adresse.
2. Dans le `Dockerfile` de ce dépôt, mettre à jour les
   arguments `HARNAIS_URL` et `HARNAIS_SHA256`, et dans le
   workflow, l'étiquette de version.
3. Pousser sur `main` : le workflow publie la nouvelle
   image.

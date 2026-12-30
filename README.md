**Crée le serveur Hetzner, le volume, les DNS et les accès de déploiement du raccourcisseur d'URL.**

<img src="https://skillicons.dev/icons?i=terraform,linux" width="84" alt="Stack">

<img src="./docs/titles/providers.svg" width="100%" alt="Providers">

| Provider | Ce qu'il crée |
|---|---|
| `hcloud` | Le serveur, le volume et la clé ssh |
| `gandi` | Les DNS `short.` et `panel.` |
| `github` | La variable `DEPLOY_HOST` et le secret `DEPLOY_SSH_KEY` de `urlshortener-infra` |
| `tls` | La paire de clés ssh utilisée par le CI |

<img src="./docs/titles/choix.svg" width="100%" alt="Choix">

- Le volume est attaché après la création du serveur parce que `init.sh` a besoin de son id, puis attaché
- Les tokens et le mot de passe postgres sont des variables `sensitive`, ils n'apparaissent pas dans le plan
- Le `tfstate` est hébergé sur un bucket S3 aws (il contient les secrets en clair), les `tfvars` restent en local et sont dans le `.gitignore`
- `init.sh` installe docker, make et git au premier démarrage du serveur, puis clone [urlshortener-infra](https://github.com/louisdumon/urlshortener-infra) et lance l'application

Le projet complet est présenté dans [urlshortener-infra](https://github.com/louisdumon/urlshortener-infra).

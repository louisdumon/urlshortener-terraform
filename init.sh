#!/bin/bash
sudo apt remove $(dpkg --get-selections docker.io docker-compose docker-doc docker-buildx podman-docker containerd runc | cut -f1) -y

# Installation docker, make, git
sudo apt update
sudo apt install ca-certificates curl -y
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
sudo tee /etc/apt/sources.list.d/docker.sources <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: $(. /etc/os-release && echo "$VERSION_CODENAME")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
sudo apt update -y
sudo apt install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin git make -y

# Ajout des clés et tokens

# Clé GHCR
echo "${token_ghcr_pull}" | docker login ghcr.io -u louisdumon --password-stdin

# Clé pour pull l'infra
echo "${ssh_server_to_gh}" > ~/.ssh/id_ed25519
chmod 600 ~/.ssh/id_ed25519
ssh-keyscan github.com >> /root/.ssh/known_hosts

# Clé pour que github mette à jour l'infra quand un commit est fait
echo 'restrict,command="/root/${repo_infra}/deploy.sh" ${ssh_gh_to_server_pub}' >> /root/.ssh/authorized_keys

# Infra
cd ~
git clone git@github.com:${repo_owner}/${repo_infra}.git
cd ${repo_infra}
### .env
cat << EOF >> .env
DOMAIN="${domain}"
POSTGRES_USER="${postgres_user}"
POSTGRES_DB="${postgres_db}"
PGPORT="${postgres_port}"
EOF
### secrets
mkdir -p secrets
echo ${postgres_password} > secrets/postgres_password

### volume
while [ ! -e ${volume_device} ]; do sleep 1; done
mkdir -p postgre_data
mount "${volume_device}" postgre_data

make up

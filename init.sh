#!/bin/bash
sudo apt remove $(dpkg --get-selections docker.io docker-compose docker-doc docker-buildx podman-docker containerd runc | cut -f1) -y

# Install docker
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
sudo apt install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin -y

# Install git
sudo apt install git -y

# Pulling shortener image
echo "${ghcr_token}" | docker login ghcr.io -u louisdumon --password-stdin
docker pull ghcr.io/louisdumon/shortener:62e4eff89a56d62190c93e0de470c8cebf3b219c

# Deploy key
echo "${deploy_key}" > ~/.ssh/id_ed25519
chmod 600 ~/.ssh/id_ed25519
ssh-keyscan github.com >> /root/.ssh/known_hosts

# Pull l'infra
cd ~
git clone git@github.com:louisdumon/urlshortener-infra.git
cd urlshortener-infra

## .env et password
cat << EOF >> .env
DOMAIN="${domain}"
POSTGRES_USER="${postgres_user}"
POSTGRES_DB="${postgres_db}"
PGPORT="${postgres_port}"
EOF
mkdir -p secrets
echo ${postgres_password} > secrets/postgres_password

docker compose up



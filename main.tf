terraform {
  required_version = "1.17.3"
  required_providers {
    hcloud = {
      source  = "hetznercloud/hcloud"
      version = "1.72.0"
    }
    gandi = {
      version = "~> 2.3.0"
      source  = "go-gandi/gandi"
    }
    github = {
      version = "~> 6.13.0"
      source  = "integrations/github"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.4"
    }
  }
  cloud {
    organization = "louisdumon"

    workspaces {
      name = "urlshortener"
    }
  }
}

data "hcloud_image" "debian" {
  name              = "debian-12"
  with_architecture = "x86"
}

# Variables
variable "token_hetzner" { sensitive = true }
variable "token_gandi" { sensitive = true }
variable "token_ghcr_pull" { sensitive = true }      # Permet l'accès à ghcr pour pull l'image urlshortener
variable "token_github_actions" { sensitive = true } # Permet l'envoi du host et ssh key a urlshortener-infra
variable "postgres_user" {}
variable "postgres_db" {}
variable "postgres_port" {}
variable "postgres_password" { sensitive = true }
variable "domain" {
  type = string
  validation {
    condition     = !startswith(var.domain, "http")
    error_message = "Only the domain"
  }
}
variable "repo_infra" {}
variable "repo_owner" {}

resource "tls_private_key" "ssh_gh_to_server" {
  algorithm = "ED25519"
}
resource "tls_private_key" "ssh_server_to_gh" {
  algorithm = "ED25519"
}

# Hetzner
provider "hcloud" { token = var.token_hetzner }
resource "hcloud_ssh_key" "main" {
  for_each = {
    ecole = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIG5RpbtVBHJ8tiNRTKAMbhOHdZEh66z+lsRL0NZrF/54 neguentropique@proton.me"
  }
  name       = each.key
  public_key = each.value # Ajoute la clé ssh locale aux clés autorisées sur le serveur
}

resource "hcloud_volume" "db" {
  name     = "volume_db"
  size     = 10
  format   = "ext4"
  location = "hel1"
  lifecycle {
    prevent_destroy = true # en true permet d'éviter un destroy et de forcer à utiliser -replace
  }
}
resource "hcloud_server" "server" {
  depends_on  = [github_repository_deploy_key.server_to_gh]
  name        = "coolhostname"
  image       = "debian-12"
  server_type = "cpx02"
  location    = "hel1"
  ssh_keys    = [for key in hcloud_ssh_key.main : key.id]
  user_data = templatefile("./init.sh", {
    token_ghcr_pull      = var.token_ghcr_pull,
    ssh_server_to_gh     = tls_private_key.ssh_server_to_gh.private_key_openssh,
    postgres_user        = var.postgres_user,
    postgres_db          = var.postgres_db,
    postgres_port        = var.postgres_port,
    postgres_password    = var.postgres_password,
    domain               = var.domain,
    ssh_gh_to_server_pub = trimspace(tls_private_key.ssh_gh_to_server.public_key_openssh),
    repo_owner           = var.repo_owner,
    repo_infra           = var.repo_infra,
    volume_device        = hcloud_volume.db.linux_device
  })
}
resource "hcloud_volume_attachment" "db" { # on attach après car on doit passer l'id du volume au init.sh
  volume_id = hcloud_volume.db.id
  server_id = hcloud_server.server.id
}


# Gandi
provider "gandi" {
  personal_access_token = var.token_gandi
}

module "dns" {
  source = "./modules/dns/"
  domain = var.domain
  ip     = hcloud_server.server.ipv4_address
}

# Github
provider "github" {
  owner = var.repo_owner
  token = var.token_github_actions
}
### urlshortener-infra possède une github action qui pull et docker compose up le repo sur le serveur quand je commit une nouvelle version
### il faut lui fournir une clé ssh et l'ip du serveur pour qu'il s'y connecte et effectue les actions
resource "github_actions_variable" "deploy_host" {
  repository    = var.repo_infra
  variable_name = "DEPLOY_HOST"
  value         = hcloud_server.server.ipv4_address
}
resource "github_actions_secret" "ssh_gh_to_server" {
  repository  = var.repo_infra
  secret_name = "DEPLOY_SSH_KEY"
  value       = tls_private_key.ssh_gh_to_server.private_key_openssh
}
resource "github_repository_deploy_key" "server_to_gh" {
  repository = var.repo_infra
  title      = "server_to_gh"
  key        = trimspace(tls_private_key.ssh_server_to_gh.public_key_openssh)
  read_only  = true
}

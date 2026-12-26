terraform {
  required_providers {
    hcloud = {
      source  = "hetznercloud/hcloud"
      version = "1.72.0"
    }
	gandi = {
      version = "~> 2.3.0"
      source   = "go-gandi/gandi"
    }
  }
}


# Variables
variable "hcloud_token" { sensitive = true }
variable "gandi_token" { sensitive = true }
variable "ghcr_token" { sensitive = true }
variable "postgres_user" {}
variable "postgres_db" {}
variable "postgres_port" {}
variable "postgres_password" { sensitive = true }
variable "domain" {}

provider "hcloud" { token = var.hcloud_token }
resource "hcloud_ssh_key" "main" {
  name       = "my-ssh-key"
  public_key = file("~/.ssh/id_ed25519.pub")
}
resource "hcloud_server" "my_server" {
	name = "coolhostname"
	image = "debian-12"
	server_type = "cpx02"
	location = "hel1"
	ssh_keys = [hcloud_ssh_key.main.id]
	user_data = templatefile("./init.sh", {ghcr_token = var.ghcr_token, deploy_key = file("~/.ssh/terraform_shortener"), postgres_user = var.postgres_user, postgres_db = var.postgres_db, postgres_port = var.postgres_port, postgres_password = var.postgres_password, domain = var.domain})
}

provider "gandi" {
 	personal_access_token = var.gandi_token
}
resource "gandi_livedns_record" "panel" {
	zone = var.domain
	name = "panel"
	ttl = 300
	type = "A"
	values = [hcloud_server.my_server.ipv4_address]
}
resource "gandi_livedns_record" "short" {
	zone = var.domain
	name = "short"
	ttl = 300
	type = "A"
	values = [hcloud_server.my_server.ipv4_address]
}

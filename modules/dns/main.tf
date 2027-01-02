terraform {
  required_providers {
    gandi = {
      version = "~> 2.3.0"
      source  = "go-gandi/gandi"
    }
  }
}

variable "domain" {}
variable "ip" {}

resource "gandi_livedns_record" "urlshortener" {
  zone   = var.domain
  name   = "urlshortener"
  ttl    = 300
  type   = "A"
  values = [var.ip]
}

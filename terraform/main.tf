terraform {
  required_version = ">= 1.9.0"

  backend "kubernetes" {
    secret_suffix = "fastapi-state"
    namespace     = "kanbah519-dev"
    config_path   = "~/.kube/config"
  }

  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.33"
    }
  }
}

provider "kubernetes" {
  config_path = "~/.kube/config"
}

variable "namespace_name" {
  description = "Namespace existant dans OpenShift Developer Sandbox"
  type        = string
  validation {
    condition     = length(var.namespace_name) <= 63 && can(regex("^[a-z0-9]([-a-z0-9]*[a-z0-9])?$", var.namespace_name))
    error_message = "Le namespace doit être un nom Kubernetes valide."
  }
}

resource "kubernetes_config_map" "app_config" {
  metadata {
    name      = "fastapi-config"
    namespace = var.namespace_name
  }

  data = {
    APP_NAME    = "fastapi-starter"
    ENVIRONMENT = "production"
  }
}

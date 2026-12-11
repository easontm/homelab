# Webserver PVCs
resource "kubernetes_persistent_volume_claim_v1" "data" {
  metadata {
    name      = "data"
    namespace = kubernetes_namespace_v1.paperless_ngx.metadata[0].name
  }

  spec {
    storage_class_name = var.nfs_storage_class_name
    access_modes       = ["ReadWriteOnce"]
    resources {
      requests = {
        storage = var.webserver_data_storage_size
      }
    }
  }
}

resource "kubernetes_persistent_volume_claim_v1" "media" {
  metadata {
    name      = "media"
    namespace = kubernetes_namespace_v1.paperless_ngx.metadata[0].name
  }

  spec {
    storage_class_name = var.nfs_storage_class_name
    access_modes       = ["ReadWriteOnce"]
    resources {
      requests = {
        storage = var.webserver_media_storage_size
      }
    }
  }
}

resource "kubernetes_persistent_volume_claim_v1" "webserver_export" {
  metadata {
    name      = "webserver-export"
    namespace = kubernetes_namespace_v1.paperless_ngx.metadata[0].name
  }

  spec {
    storage_class_name = var.nfs_storage_class_name
    access_modes       = ["ReadWriteOnce"]
    resources {
      requests = {
        storage = var.webserver_export_storage_size
      }
    }
  }
}

resource "kubernetes_persistent_volume_claim_v1" "webserver_consume" {
  metadata {
    name      = "webserver-consume"
    namespace = kubernetes_namespace_v1.paperless_ngx.metadata[0].name
  }

  spec {
    storage_class_name = var.consume_storage_class_name
    access_modes       = ["ReadWriteOnce"]
    resources {
      requests = {
        storage = var.webserver_consume_storage_size
      }
    }
  }
}

# Webserver ConfigMap for environment variables
resource "kubernetes_config_map_v1" "webserver_env" {
  metadata {
    name      = "webserver-env"
    namespace = kubernetes_namespace_v1.paperless_ngx.metadata[0].name
  }

  data = merge(
    {
      PAPERLESS_DBENGINE                = "postgresql"
      PAPERLESS_DBHOST                  = "db"
      PAPERLESS_REDIS                   = "redis://broker:6379"
      PAPERLESS_TIKA_ENABLED            = "1"
      PAPERLESS_TIKA_ENDPOINT           = "http://tika:9998"
      PAPERLESS_TIKA_GOTENBERG_ENDPOINT = "http://gotenberg:3000"
    },
    # https://docs.paperless-ngx.com/configuration/#PAPERLESS_ENABLE_COMPRESSION
    # See also OIDC secret below
    var.oidc_provider_url != null && var.oidc_client_secret != null ? {
      PAPERLESS_APPS = "allauth.socialaccount.providers.openid_connect"
    } : {},
    var.paperless_env_vars
  )
}

# OIDC Secret — created only when oidc_client_secret is provided.
# Contains the full PAPERLESS_SOCIALACCOUNT_PROVIDERS JSON with the raw client secret.
# https://docs.paperless-ngx.com/configuration/#PAPERLESS_SOCIALACCOUNT_PROVIDERS
resource "kubernetes_secret_v1" "oidc" {
  count = var.oidc_client_secret != null ? 1 : 0

  metadata {
    name      = "paperless-oidc"
    namespace = kubernetes_namespace_v1.paperless_ngx.metadata[0].name
  }

  lifecycle {
    precondition {
      condition     = var.oidc_provider_url != null && trimspace(var.oidc_provider_url) != ""
      error_message = "oidc_provider_url must be set when oidc_client_secret is set."
    }
  }

  data = {
    PAPERLESS_SOCIALACCOUNT_PROVIDERS = jsonencode({
      openid_connect = {
        APPS = [
          {
            provider_id = "authelia"
            name        = "Authelia"
            client_id   = "paperless"
            secret      = var.oidc_client_secret
            settings = {
              server_url        = var.oidc_provider_url
              token_auth_method = "client_secret_basic"
            }
          }
        ]
      }
    })
  }
}

# Webserver Deployment
resource "kubernetes_deployment_v1" "webserver" {
  metadata {
    name      = "webserver"
    namespace = kubernetes_namespace_v1.paperless_ngx.metadata[0].name
    labels = {
      app       = "paperless-ngx"
      component = "webserver"
    }
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app       = "paperless-ngx"
        component = "webserver"
      }
    }

    strategy {
      type = "Recreate"
    }

    template {
      metadata {
        labels = {
          app       = "paperless-ngx"
          component = "webserver"
        }
      }

      spec {
        container {
          name  = "webserver"
          image = var.paperless_ngx_image

          readiness_probe {
            exec {
              # Match the upstream image's HTTP health check after initialization.
              command = ["curl", "-fs", "-S", "-L", "--max-time", "2", "http://localhost:8000"]
            }

            period_seconds    = 10
            timeout_seconds   = 5
            failure_threshold = 3
          }

          env_from {
            config_map_ref {
              name = kubernetes_config_map_v1.webserver_env.metadata[0].name
            }
          }

          dynamic "env_from" {
            for_each = var.oidc_client_secret != null ? [1] : []
            content {
              secret_ref {
                name = kubernetes_secret_v1.oidc[0].metadata[0].name
              }
            }
          }

          env {
            name = "PAPERLESS_SECRET_KEY"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.paperless.metadata[0].name
                key  = "PAPERLESS_SECRET_KEY"
              }
            }
          }

          env {
            name = "PAPERLESS_DBPASS"
            value_from {
              secret_key_ref {
                name = kubernetes_secret_v1.db_secret.metadata[0].name
                key  = "POSTGRES_PASSWORD"
              }
            }
          }

          port {
            container_port = 8000
            protocol       = "TCP"
          }

          resources {
            limits = {
              cpu    = "2"
              memory = "4096Mi"
            }
            requests = {
              cpu    = "100m"
              memory = "256Mi"
            }
          }

          volume_mount {
            name       = "data"
            mount_path = "/usr/src/paperless/data"
          }

          volume_mount {
            name       = "media"
            mount_path = "/usr/src/paperless/media"
          }

          volume_mount {
            name       = "webserver-export"
            mount_path = "/usr/src/paperless/export"
          }

          volume_mount {
            name       = "webserver-consume"
            mount_path = "/usr/src/paperless/consume"
          }
        }

        restart_policy = "Always"

        volume {
          name = "data"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.data.metadata[0].name
          }
        }

        volume {
          name = "media"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.media.metadata[0].name
          }
        }

        volume {
          name = "webserver-export"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.webserver_export.metadata[0].name
          }
        }

        volume {
          name = "webserver-consume"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.webserver_consume.metadata[0].name
          }
        }
      }
    }
  }
}

# Webserver Service
resource "kubernetes_service_v1" "webserver" {
  metadata {
    name      = "webserver"
    namespace = kubernetes_namespace_v1.paperless_ngx.metadata[0].name
    labels = {
      app       = "paperless-ngx"
      component = "webserver"
    }
  }

  spec {
    selector = {
      app       = "paperless-ngx"
      component = "webserver"
    }

    port {
      name        = "8000"
      port        = 8000
      target_port = 8000
    }
  }
}

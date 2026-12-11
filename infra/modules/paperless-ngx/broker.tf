# Broker (Redis) PVC
resource "kubernetes_persistent_volume_claim_v1" "redisdata" {
  wait_until_bound = false
  metadata {
    name      = "redisdata"
    namespace = kubernetes_namespace_v1.paperless_ngx.metadata[0].name
  }

  spec {
    storage_class_name = var.iscsi_storage_class_name != "" ? var.iscsi_storage_class_name : var.nfs_storage_class_name
    access_modes       = ["ReadWriteOnce"]
    resources {
      requests = {
        storage = var.broker_storage_size
      }
    }
  }
}

# Broker Deployment
resource "kubernetes_deployment_v1" "broker" {
  metadata {
    name      = "broker"
    namespace = kubernetes_namespace_v1.paperless_ngx.metadata[0].name
    labels = {
      app       = "paperless-ngx"
      component = "broker"
    }
  }

  spec {
    replicas = 1

    selector {
      match_labels = {
        app       = "paperless-ngx"
        component = "broker"
      }
    }

    strategy {
      type = "Recreate"
    }

    template {
      metadata {
        labels = {
          app       = "paperless-ngx"
          component = "broker"
        }
      }

      spec {
        security_context {
          fs_group    = 999
          run_as_user = 999
        }

        container {
          name  = "broker"
          image = var.redis_image

          readiness_probe {
            exec {
              # redis-cli can exit successfully for error replies such as LOADING.
              command = ["sh", "-ec", "test \"$(redis-cli -h 127.0.0.1 ping)\" = PONG"]
            }

            period_seconds    = 10
            timeout_seconds   = 5
            failure_threshold = 3
          }

          resources {
            limits = {
              cpu    = "250m"
              memory = "256Mi"
            }
            requests = {
              cpu    = "50m"
              memory = "64Mi"
            }
          }

          volume_mount {
            name       = "redisdata"
            mount_path = "/data"
          }
        }

        restart_policy = "Always"

        volume {
          name = "redisdata"
          persistent_volume_claim {
            claim_name = kubernetes_persistent_volume_claim_v1.redisdata.metadata[0].name
          }
        }
      }
    }
  }
}

# Broker Service
resource "kubernetes_service_v1" "broker" {
  metadata {
    name      = "broker"
    namespace = kubernetes_namespace_v1.paperless_ngx.metadata[0].name
  }

  spec {
    selector = {
      app       = "paperless-ngx"
      component = "broker"
    }

    port {
      port = 6379
    }
  }
}

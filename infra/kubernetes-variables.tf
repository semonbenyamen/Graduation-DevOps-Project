# ============================================================
# KUBERNETES APPLICATION VARIABLES
# ============================================================

variable "kubernetes_namespace" {
  description = "Kubernetes namespace used by the Track System application."
  type        = string
  default     = "track-system"
}

variable "backend_service_account_name" {
  description = "Kubernetes service account used by the backend pods."
  type        = string
  default     = "track-system-backend"
}
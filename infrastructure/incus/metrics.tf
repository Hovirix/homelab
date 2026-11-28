variable "incus_metrics_certificate" {
  description = "Public certificate for Alloy's metrics-only identity."
  type        = string
}

resource "incus_certificate" "metrics" {
  name        = "alloy-metrics"
  type        = "metrics"
  certificate = var.incus_metrics_certificate
}

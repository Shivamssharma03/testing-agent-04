locals {
  name = "${var.application_name}-${var.environment}"

  tags = {
    Application = var.application_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

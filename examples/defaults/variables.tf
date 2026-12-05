variable "enable_telemetry" {
  type        = bool
  default     = true
  description = "Whether to enable AVM telemetry. See https://aka.ms/avm/telemetryinfo."
  nullable    = false
}

variable "location" {
  type        = string
  default     = "westeurope"
  description = "The Azure region for the example."
  nullable    = false
}

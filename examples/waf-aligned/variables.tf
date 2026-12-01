variable "enable_telemetry" {
  type        = bool
  default     = true
  description = "This variable controls whether or not telemetry is enabled for the module. For more information see https://aka.ms/avm/telemetryinfo. If it is set to false, then no telemetry will be collected."
  nullable    = false
}

variable "location" {
  type        = string
  default     = "westeurope"
  description = "The Azure region. Must support Premium SSD ZRS and Disk Access private endpoints."
  nullable    = false
}

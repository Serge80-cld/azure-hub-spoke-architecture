variable "location" {
  type        = string
  description = "Azure region"
  default     = "francecentral"
}

variable "tags" {
  type = map(string)
  default = {
    environment = "lab"
    owner       = "serge"
  }
}

variable "location" {
  description = "Azure region for every resource."
  type        = string
  default     = "centralus"
}

variable "public_access_cidrs" {
  description = "CIDR blocks allowed to reach the AKS API server, e.g. your own IP as x.x.x.x/32."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

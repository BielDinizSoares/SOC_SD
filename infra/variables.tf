variable "region" {
  type    = string
  default = "us-east-2"
}

variable "alert_email" {
  type = string
}

variable "ssh_public_key_path" {
  type    = string
  default = "~/.ssh/soc-lab.pub"
}

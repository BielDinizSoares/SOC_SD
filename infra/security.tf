data "http" "my_ip" {
  url = "https://checkip.amazonaws.com"
}

locals {
  my_ip = "${chomp(data.http.my_ip.response_body)}/32"

  admin_ports = {
    ssh             = 22
    wazuh_dashboard = 443
    wazuh_eventos   = 1514
    wazuh_registro  = 1515
    thehive         = 9000
    cortex          = 9001
  }
}

resource "aws_security_group" "soc" {
  name        = "soc-lab-sg"
  description = "SOC lab: acesso so do IP do dono; trafego livre entre as VMs"
  vpc_id      = aws_vpc.lab.id

  dynamic "ingress" {
    for_each = local.admin_ports
    content {
      description = ingress.key
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = [local.my_ip]
    }
  }

  ingress {
    description = "trafego interno do laboratorio"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "soc-lab-sg" }
}

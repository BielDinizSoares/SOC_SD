data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

resource "aws_key_pair" "lab" {
  key_name   = "soc-lab"
  public_key = file(pathexpand(var.ssh_public_key_path))
}

locals {
  disk_gb = {
    wazuh   = 40
    thehive = 30
    cortex  = 30
  }
}

resource "aws_instance" "soc" {
  for_each = local.disk_gb

  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "m7i-flex.large"
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.soc.id]
  key_name               = aws_key_pair.lab.key_name
  user_data              = file("${path.module}/scripts/${each.key}.sh")

  metadata_options { http_tokens = "required" }

  root_block_device {
    volume_size = each.value
    volume_type = "gp3"
  }

  lifecycle { ignore_changes = [user_data] }

  tags = { Name = "soc-${each.key}" }
}

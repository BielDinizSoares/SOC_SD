output "meu_ip" {
  value = local.my_ip
}

output "urls" {
  value = {
    wazuh   = "https://${aws_instance.soc["wazuh"].public_ip}"
    thehive = "http://${aws_instance.soc["thehive"].public_ip}:9000"
    cortex  = "http://${aws_instance.soc["cortex"].public_ip}:9001"
  }
}

output "cortex_interno" {
  value = "http://${aws_instance.soc["cortex"].private_ip}:9001"
}

output "wazuh_ip" {
  value = aws_instance.soc["wazuh"].public_ip
}

output "ssh" {
  value = { for k, vm in aws_instance.soc : k => "ssh -i ~/.ssh/soc-lab ubuntu@${vm.public_ip}" }
}

output "thehive_interno" {
  value = "http://${aws_instance.soc["thehive"].private_ip}:9000"
}

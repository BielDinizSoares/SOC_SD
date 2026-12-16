import ipaddress
import json
import sys
import urllib.request
from datetime import datetime

LOG = "/var/ossec/logs/integrations.log"
CAMPOS_IP = ["srcip", "dstip", "id.orig_h", "id.resp_h", "answers"]
CAMPOS_DOMINIO = ["query", "host", "server_name"]
CAMPOS_HASH = ["md5", "sha1", "sha256"]


def log(msg):
    with open(LOG, "a") as f:
        f.write(f"{datetime.now():%Y-%m-%d %H:%M:%S} custom-thehive: {msg}\n")


def achatar(d, prefixo=""):
    plano = {}
    for chave, valor in d.items():
        nome = f"{prefixo}{chave}"
        if isinstance(valor, dict):
            plano.update(achatar(valor, nome + "."))
        else:
            plano[nome] = valor
    return plano


def tags_ip(valor):
    try:
        ip = ipaddress.ip_address(valor)
    except ValueError:
        return None
    return [] if ip.is_global else ["privado"]


def observaveis(dados):
    vistos, saida = set(), []
    for tipo, campos in (("ip", CAMPOS_IP), ("domain", CAMPOS_DOMINIO), ("hash", CAMPOS_HASH)):
        for campo in campos:
            valores = dados.get(campo)
            for valor in valores if isinstance(valores, list) else [valores]:
                valor = str(valor) if valor else ""
                if not valor or (tipo, valor) in vistos:
                    continue
                tags = [campo]
                if tipo == "ip":
                    extra = tags_ip(valor)
                    if extra is None:
                        continue
                    tags += extra
                vistos.add((tipo, valor))
                saida.append({"dataType": tipo, "data": valor, "tags": tags})
    return saida


def severidade(nivel):
    if nivel >= 13:
        return 4
    if nivel >= 12:
        return 3
    if nivel >= 10:
        return 2
    return 1


def montar_alerta(alerta):
    regra = alerta["rule"]
    agente = alerta.get("agent", {}).get("name", "desconhecido")
    dados = achatar(alerta.get("data", {}))
    corpo = json.dumps(alerta, indent=2, ensure_ascii=False)
    return {
        "type": "wazuh",
        "source": f"wazuh:{agente}",
        "sourceRef": alerta["id"],
        "title": regra["description"],
        "description": (
            f"**Regra:** {regra['id']} (nível {regra['level']})  \n"
            f"**Agente:** {agente}  \n"
            f"**Origem do log:** {alerta.get('location', '-')}\n\n"
            f"```json\n{corpo}\n```"
        ),
        "severity": severidade(int(regra["level"])),
        "tags": ["wazuh", f"regra:{regra['id']}", *regra.get("groups", [])],
        "observables": observaveis(dados),
    }


def enviar(url, chave, alerta):
    req = urllib.request.Request(
        f"{url.rstrip('/')}/api/v1/alert",
        data=json.dumps(alerta).encode(),
        headers={"Authorization": f"Bearer {chave}", "Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=10) as resp:
        return resp.status


def main():
    arquivo, chave, url = sys.argv[1], sys.argv[2], sys.argv[3]
    with open(arquivo) as f:
        alerta = json.load(f)
    try:
        status = enviar(url, chave, montar_alerta(alerta))
        log(f"alerta {alerta['id']} (regra {alerta['rule']['id']}) enviado: HTTP {status}")
    except Exception as erro:
        log(f"falha ao enviar alerta {alerta.get('id')}: {erro}")
        sys.exit(1)


if __name__ == "__main__":
    main()

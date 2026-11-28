"""Refuerzo opcional (no lo exige la pauta): snapshot diario de los volúmenes de web-{{NN}} y bd-{{NN}}.

Adaptado del patrón EventBridge → Lambda de la evaluación anterior (allí respaldaba RDS en S3).
Aquí la base vive en bd-{{NN}} (EC2), así que la Lambda NO toca la base: solo pide a EC2 snapshots
de los discos y borra los que creó hace más de RETENCION_DIAS días. No necesita credenciales en
el código: usa el rol de ejecución (en AWS Academy, LabRole).

Consola: Lambda → Crear función → Python 3.12 → rol existente LabRole → pegar este código.
Configuración → Variables de entorno: NN={{NN}}, RETENCION_DIAS={{RETENCION}} · Tiempo de espera: 1 min.
Programación: EventBridge Scheduler → cron(59 23 * * ? *) zona America/Santiago → destino esta Lambda.
"""
import datetime
import os

import boto3

NN = os.environ.get("NN", "{{NN}}")
RETENCION_DIAS = int(os.environ.get("RETENCION_DIAS", "{{RETENCION}}"))
HOSTS = [f"web-{NN}", f"bd-{NN}"]
ec2 = boto3.client("ec2")


def lambda_handler(event, context):
    hoy = datetime.datetime.now(datetime.timezone.utc)
    creados, borrados = [], []

    reservas = ec2.describe_instances(Filters=[{"Name": "tag:Name", "Values": HOSTS}])["Reservations"]
    for inst in (i for r in reservas for i in r["Instances"]):
        if inst["State"]["Name"] == "terminated":
            continue
        nombre = next((t["Value"] for t in inst.get("Tags", []) if t["Key"] == "Name"), inst["InstanceId"])
        for disco in inst.get("BlockDeviceMappings", []):
            vol = disco["Ebs"]["VolumeId"]
            snap = ec2.create_snapshot(
                VolumeId=vol,
                Description=f"ti3062-{NN} {nombre} {disco['DeviceName']} automatico {hoy:%Y-%m-%d}",
                TagSpecifications=[{"ResourceType": "snapshot", "Tags": [
                    {"Key": "Name", "Value": f"auto-{nombre}-{hoy:%Y%m%d}"},
                    {"Key": "Proyecto", "Value": f"ti3062-{NN}"},
                    {"Key": "Origen", "Value": "lambda-snapshots"},
                ]}],
            )
            creados.append(f"{snap['SnapshotId']} ({nombre} {disco['DeviceName']})")

    # Retención: solo borra snapshots creados por esta Lambda (los manuales de la evidencia no se tocan)
    limite = hoy - datetime.timedelta(days=RETENCION_DIAS)
    paginas = ec2.get_paginator("describe_snapshots").paginate(
        OwnerIds=["self"], Filters=[{"Name": "tag:Origen", "Values": ["lambda-snapshots"]},
                                    {"Name": "tag:Proyecto", "Values": [f"ti3062-{NN}"]}])
    for snap in (s for p in paginas for s in p["Snapshots"]):
        if snap["StartTime"] < limite:
            ec2.delete_snapshot(SnapshotId=snap["SnapshotId"])
            borrados.append(snap["SnapshotId"])

    resultado = {"creados": creados, "borrados": borrados}
    print(resultado)  # queda en CloudWatch Logs: es la evidencia de cada ejecución
    return resultado

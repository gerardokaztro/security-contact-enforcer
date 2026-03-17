# 🔒 security-contact-enforcer

> Asigna y mantiene el contacto de seguridad en todas las cuentas de tu AWS Organization — automáticamente, cada vez que se crea una cuenta nueva vía Control Tower.

[![Python](https://img.shields.io/badge/Python-3.9+-3776AB?style=flat&logo=python&logoColor=white)](https://python.org)
[![AWS](https://img.shields.io/badge/AWS-boto3-FF9900?style=flat&logo=amazonaws&logoColor=white)](https://boto3.amazonaws.com)
[![Terraform](https://img.shields.io/badge/Terraform-1.14+-7B42BC?style=flat&logo=terraform&logoColor=white)](https://terraform.io)
[![License](https://img.shields.io/badge/License-MIT-green?style=flat)](LICENSE)
[![Author](https://img.shields.io/badge/AWS-Security%20Hero-FF9900?style=flat&logo=amazonaws&logoColor=white)](https://aws.amazon.com/developer/community/heroes/)

---

## ¿Qué hace?

`security-contact-enforcer` es una Lambda que recorre todas las cuentas activas de tu AWS Organization y garantiza que cada una tenga un contacto de seguridad asignado. Por cada cuenta:

- ✅ Si **no tiene contacto** — lo asigna
- ✅ Si **tiene contacto con valores distintos** — lo actualiza
- ✅ Si **tiene contacto correcto** — no hace nada (idempotente)

Al finalizar, envía una notificación con el resumen de cuentas asignadas, actualizadas y sin cambios.

La Lambda se dispara automáticamente cada vez que Control Tower termina de provisionar una cuenta nueva — sin intervención manual.

---

## ¿Por qué existe esto?

El [AWS Security Maturity Model](https://maturitymodel.security.aws.dev/) recomienda tener un contacto de seguridad en cada cuenta para recibir alertas críticas de AWS. En entornos con múltiples cuentas, esto se convierte en un proceso manual y propenso a omisiones.

Este proyecto lo automatiza completamente.

> Lee el post completo → [roadtocloudsec.hashnode.dev](https://roadtocloudsec.la/post/automatice-security-contact-enforcer-aws-organizations-lambda-terraform)

---

## Arquitectura

```
Control Tower (Management)
  → CreateManagedAccount
  → EventBridge Rule
  → Custom Event Bus (Security account)
  → EventBridge Rule
  → Lambda
  → account:GetAlternateContact / PutAlternateContact
  → Slack / MS Teams notification
```

El Custom Event Bus en la cuenta Security actúa como punto central de eventos — permite agregar nuevos consumidores (GuardDuty, Config, etc.) sin tocar la cuenta Management.

---

## Prerequisitos

- Terraform >= 1.14.0
- AWS CLI con acceso admin a tu cuenta Security y Management
- AWS Control Tower configurado en tu organización
- Un bucket S3 para el Terraform state (se crea manualmente — ver instrucciones abajo)
- Trusted Access habilitado entre Organizations y Account Management (se habilita una sola vez — ver instrucciones abajo)
- Un rol en Management con permisos para leer la organización y asumir roles en cuentas hijas (se crea manualmente — ver instrucciones abajo)
- Un webhook URL de Slack o MS Teams

---

## Inicio rápido

### Paso 1 — Habilitar Trusted Access (una sola vez)

```bash
aws organizations enable-aws-service-access \
  --service-principal account.amazonaws.com \
  --profile YOUR-MANAGEMENT-PROFILE
```

### Paso 2 — Crear el bucket de Terraform state (una sola vez)

```bash
# Reemplazá ACCOUNT-ID con el ID de tu cuenta Security
aws s3api create-bucket \
  --bucket security-contact-enforcer-tfstate-ACCOUNT-ID \
  --region YOUR-REGION \
  --create-bucket-configuration LocationConstraint=YOUR-REGION \
  --profile YOUR-SECURITY-PROFILE

aws s3api put-bucket-versioning \
  --bucket security-contact-enforcer-tfstate-ACCOUNT-ID \
  --versioning-configuration Status=Enabled \
  --profile YOUR-SECURITY-PROFILE

aws s3api put-public-access-block \
  --bucket security-contact-enforcer-tfstate-ACCOUNT-ID \
  --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true" \
  --profile YOUR-SECURITY-PROFILE
```

> **Nota:** Si tu cuenta Security está en `us-east-1`, omitir `--region` y `LocationConstraint` es correcto — la API de S3 tiene un comportamiento particular con esa región.

### Paso 3 — Crear el rol en la cuenta Management (una sola vez)

Este rol permite que la Lambda en Security liste las cuentas de la organización y asigne contactos cross-account.

```bash
# Reemplazá SECURITY-ACCOUNT-ID con el ID de tu cuenta Security
aws iam create-role \
  --role-name security-contact-enforcer-org-reader \
  --assume-role-policy-document '{
    "Version": "2012-10-17",
    "Statement": [{
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::SECURITY-ACCOUNT-ID:role/security-contact-enforcer-role"
      },
      "Action": "sts:AssumeRole"
    }]
  }' \
  --profile YOUR-MANAGEMENT-PROFILE

aws iam attach-role-policy \
  --role-name security-contact-enforcer-org-reader \
  --policy-arn arn:aws:iam::aws:policy/AWSOrganizationsReadOnlyAccess \
  --profile YOUR-MANAGEMENT-PROFILE

aws iam put-role-policy \
  --role-name security-contact-enforcer-org-reader \
  --policy-name account-contacts-policy \
  --policy-document '{
    "Version": "2012-10-17",
    "Statement": [{
      "Effect": "Allow",
      "Action": [
        "account:GetAlternateContact",
        "account:PutAlternateContact"
      ],
      "Resource": "*"
    }]
  }' \
  --profile YOUR-MANAGEMENT-PROFILE
```

### Paso 4 — Configurar y desplegar Terraform

```bash
cd infra
cp backend.hcl.example backend.hcl
cp terraform.tfvars.example terraform.tfvars
```

Editá `backend.hcl`:

```hcl
bucket  = "security-contact-enforcer-tfstate-ACCOUNT-ID"
key     = "security-contact-enforcer/terraform.tfstate"
region  = "YOUR-REGION"
profile = "YOUR-SECURITY-PROFILE"
```

Editá `terraform.tfvars`:

```hcl
aws_region              = "YOUR-REGION"
security_profile        = "YOUR-SECURITY-PROFILE"
management_profile      = "YOUR-MANAGEMENT-PROFILE"
function_name           = "security-contact-enforcer"
management_account_id   = "YOUR-MANAGEMENT-ACCOUNT-ID"
security_account_id     = "YOUR-SECURITY-ACCOUNT-ID"
org_reader_role         = "security-contact-enforcer-org-reader"
audit_role              = "AWSControlTowerExecution"
secret_name             = "security-contact-enforcer/webhook"
teams_webhook_url       = "https://hooks.slack.com/services/XXX/YYY/ZZZ"
contact_name            = "YOUR-SECURITY-TEAM-NAME"
contact_title           = "YOUR-SECURITY-CONTACT-TITLE"
contact_email           = "security@yourcompany.com"
contact_phone           = "+1-555-000-0000"
```

Desplegá:

```bash
make deploy
```

---

## Uso

### Actualizar el código Python

```bash
make update
```

### Invocar la Lambda manualmente

```bash
aws lambda invoke \
  --function-name security-contact-enforcer \
  --payload '{}' \
  --cli-binary-format raw-in-base64-out \
  response.json \
  --profile YOUR-SECURITY-PROFILE \
  --region YOUR-REGION

cat response.json
```

### Validar el flujo completo

Para probar sin crear una cuenta nueva, eliminá el contacto de una cuenta existente e invocá la Lambda:

```bash
aws account delete-alternate-contact \
  --alternate-contact-type SECURITY \
  --account-id YOUR-ACCOUNT-ID \
  --profile YOUR-MANAGEMENT-PROFILE \
  --region us-east-1
```

La Lambda debería reportar `Asignadas: 1, Sin cambios: N-1`.

---

## Infraestructura desplegada

Toda la infraestructura se gestiona con Terraform:

| Recurso | Cuenta | Propósito |
|---|---|---|
| Lambda Function | Security | Corre el script de enforcement |
| EventBridge Rule | Management | Captura `CreateManagedAccount` de CT |
| Custom Event Bus | Security | Recibe eventos cross-account |
| EventBridge Rule | Security | Dispara la Lambda desde el Bus |
| IAM Role (Lambda) | Security | Permisos para asumir roles y leer secretos |
| Secrets Manager | Security | Guarda el webhook URL cifrado |
| CloudWatch Log Group | Security | Logs de la Lambda — retención 30 días |

---

## Decisiones de diseño

**Custom Event Bus cross-account vs invoke directo**

EventBridge en Management no invoca la Lambda directamente — publica en un Custom Event Bus en la cuenta Security. Esto desacopla Management de la implementación y convierte el Bus en el punto central de eventos de seguridad. Agregar nuevos consumidores (GuardDuty, Config) no requiere tocar Management.

**Idempotencia**

La Lambda no asigna ciegamente — primero lee el contacto actual, lo compara con el esperado y solo actúa si hay diferencia. Puedes correrla N veces con el mismo resultado.

**CreateManagedAccount vs CreateAccount**

El trigger correcto es `CreateManagedAccount` con `detail-type: AWS Service Event via CloudTrail` — este evento se emite cuando Control Tower *termina* de provisionar la cuenta. `CreateAccount` se emite al inicio y la cuenta todavía no está accesible.

---

## Estructura del repositorio

```
security-contact-enforcer/
├── src/
│   └── security_contact_enforcer.py   # Lambda handler
├── infra/
│   ├── main.tf                        # Orquestador
│   ├── variables.tf
│   ├── outputs.tf
│   ├── backend.hcl.example
│   ├── terraform.tfvars.example
│   └── modules/
│       ├── iam/
│       ├── secrets/
│       ├── lambda/
│       └── eventbridge/
├── Makefile
├── requirements.txt
└── README.md
```

---

## Autor

**Gerardo Castro** — AWS Security Hero · Cloud Security Engineer

Construyo herramientas de seguridad para entornos AWS reales en LATAM. Este script nació de una necesidad concreta en campo — como la mayoría de las herramientas que vale la pena usar.

🔗 [LinkedIn](https://linkedin.com/in/gerardokaztro)
🔗 [Blog](https://roadtocloudsec.la)

---

## Licencia

MIT — usalo, modificalo, compartilo. Si encontrás algo interesante con él, contame.
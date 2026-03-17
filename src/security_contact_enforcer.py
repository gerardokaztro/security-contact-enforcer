import boto3
import json
import os
import requests

def assume_role(session, account_id, role_name, session_name):
    """Asume un rol en otra cuenta y retorna credenciales temporales"""
    sts_client = session.client('sts')
    response = sts_client.assume_role(
        RoleArn=f"arn:aws:iam::{account_id}:role/{role_name}",
        RoleSessionName=session_name
    )
    return response['Credentials']

def get_accounts(org_client):
    """Retorna lista de todas las cuentas activas en la organización"""
    accounts = []
    paginator = org_client.get_paginator('list_accounts')
    for page in paginator.paginate():
        for account in page['Accounts']:
            if account['Status'] == 'ACTIVE':
                accounts.append({
                    'id': account['Id'],
                    'name': account['Name']
                })
    return accounts

def get_contact(account_client, account_id, is_management=False):
    try:
        if is_management:
            response = account_client.get_alternate_contact(
                AlternateContactType='SECURITY'
            )
        else:
            response = account_client.get_alternate_contact(
                AccountId=account_id,
                AlternateContactType='SECURITY'
            )
        return {
            'name': response['AlternateContact']['Name'],
            'email': response['AlternateContact']['EmailAddress'],
            'phone': response['AlternateContact']['PhoneNumber'],
            'title': response['AlternateContact']['Title']
        }
    except account_client.exceptions.ResourceNotFoundException:
        return None

def set_contact(account_client, account_id, contact, is_management=False):
    try:
        if is_management:
            account_client.put_alternate_contact(
                AlternateContactType='SECURITY',
                Title=contact['title'],
                Name=contact['name'],
                EmailAddress=contact['email'],
                PhoneNumber=contact['phone']
            )
        else:
            account_client.put_alternate_contact(
                AccountId=account_id,
                AlternateContactType='SECURITY',
                Title=contact['title'],
                Name=contact['name'],
                EmailAddress=contact['email'],
                PhoneNumber=contact['phone']
            )
        return True
    except Exception as e:
        print(f"ERROR set_contact {account_id}: {type(e).__name__}: {str(e)}")
        return False

def notify_teams(webhook_url, total, asignadas, actualizadas, sin_cambios):
    try:
        payload = {
            "blocks": [
                {
                    "type": "header",
                    "text": {
                        "type": "plain_text",
                        "text": "🔒 Security Contact Enforcer"
                    }
                },
                {
                    "type": "section",
                    "fields": [
                        {"type": "mrkdwn", "text": f"*Total de cuentas:*\n{total}"},
                        {"type": "mrkdwn", "text": f"*Asignadas:*\n{asignadas}"},
                        {"type": "mrkdwn", "text": f"*Actualizadas:*\n{actualizadas}"},
                        {"type": "mrkdwn", "text": f"*Sin cambios:*\n{sin_cambios}"}
                    ]
                }
            ]
        }
        response = requests.post(webhook_url, data=json.dumps(payload), headers={'Content-Type': 'application/json'})
        if response.status_code == 200:
            print("[Slack] Notificación enviada correctamente")
        return True
    except Exception as e:
        print(f"[Slack] Error al enviar notificación: {str(e)}")
        return False

def lambda_handler(event, context):
    secret_arn        = os.environ.get("MSTEAMS_WEBHOOK_URL")
    contact_name       = os.environ.get("CONTACT_NAME")
    contact_title      = os.environ.get("CONTACT_TITLE")
    contact_email      = os.environ.get("CONTACT_EMAIL")
    contact_phone      = os.environ.get("CONTACT_PHONE")
    management_account = os.environ.get("MANAGEMENT_ACCOUNT_ID")
    org_reader_role    = os.environ.get("ORGANIZATION_READER_ROLE")
    audit_role         = os.environ.get("AUDIT_ROLE")

    # Obtener webhook URL desde Secrets Manager
    aws_region = os.environ.get("AWS_REGION", "us-west-2")
    secrets_client = boto3.client('secretsmanager', region_name=aws_region)
    webhook_url = secrets_client.get_secret_value(SecretId=secret_arn)['SecretString']

    session = boto3.Session()

    if management_account:
        credentials = assume_role(
            session,
            management_account,
            org_reader_role,
            "OrgReader"
        )
        org_session = boto3.Session(
            aws_access_key_id=credentials['AccessKeyId'],
            aws_secret_access_key=credentials['SecretAccessKey'],
            aws_session_token=credentials['SessionToken']
        )
        org_client = org_session.client('organizations')
    else:
        org_client = session.client('organizations')

    accounts = get_accounts(org_client)
    total = len(accounts)
    asignadas    = 0
    actualizadas = 0
    sin_cambios  = 0

    account_client = org_session.client('account', region_name='us-east-1')

    for account in accounts:
        account_id   = account['id']
        account_name = account['name']
        is_management = account_id == management_account

        current_contact = get_contact(account_client, account_id, is_management)

        expected_contact = {
            'title': contact_title,
            'name':  contact_name,
            'email': contact_email,
            'phone': contact_phone
        }

        if current_contact is None:
            if set_contact(account_client, account_id, expected_contact, is_management):
                asignadas += 1
                print(f"Contacto asignado a {account_id} ({account_name})")
            else:
                print(f"Falló asignación en {account_id} ({account_name})")

        elif current_contact == expected_contact:
            sin_cambios += 1
            print(f"Contacto de seguridad ya estaba configurado en la cuenta {account_id} ({account_name})")

        else:
            set_contact(account_client, account_id, expected_contact, is_management)
            actualizadas += 1
            print(f"Contacto de seguridad actualizado en la cuenta {account_id} ({account_name})")

    print(f"Proceso completado. Total: {total}, Asignadas: {asignadas}, Actualizadas: {actualizadas}, Sin cambios: {sin_cambios}")

    if webhook_url:
        notify_teams(webhook_url, total, asignadas, actualizadas, sin_cambios)
    else:
        print("[Slack] MSTEAMS_WEBHOOK_URL no definida — omitiendo notificación")
import json
import boto3
from datetime import datetime, timezone
from boto3.dynamodb.types import TypeSerializer

client = boto3.client('dynamodb')
ser = TypeSerializer()

TABLE_NAME = 'appointments_table'

STARTING_ID = 0

HEADERS = {
    'Content-Type': 'application/json',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type'
}


def to_ddb(d):
    return {k: ser.serialize(v) for k, v in d.items()}


def generate_appointment_id():
    response = client.update_item(
        TableName=TABLE_NAME,
        Key={
            'a_id': {'S': 'COUNTER'}
        },
        UpdateExpression='SET last_id = if_not_exists(last_id, :start) + :inc',
        ExpressionAttributeValues={
            ':start': {'N': str(STARTING_ID)},
            ':inc': {'N': '1'}
        },
        ReturnValues='UPDATED_NEW'
    )

    # Retrieve the incremented number and convert it to a string.
    new_id = response['Attributes']['last_id']['N']

    return new_id


def lambda_handler(event, context):
    try:
        data = json.loads(event.get('body') or '{}')

        # Required fields
        required_fields = [
            'first_name',
            'last_name',
            'email',
            'procedure_name',
            'appointment_date',
            'appointment_time',
            'dentist_id'
        ]

        for field in required_fields:
            if data.get(field) is None or str(data[field]).strip() == '':
                return {
                    'statusCode': 400,
                    'headers': HEADERS,
                    'body': json.dumps({
                        'ok': False,
                        'error': f'{field} is required'
                    })
                }

        # Generate sequential appointment ID
        a_id = generate_appointment_id()

        appointment = {
            'a_id': a_id,
            'first_name': str(data['first_name']).strip(),
            'last_name': str(data['last_name']).strip(),
            'email': str(data['email']).strip(),
            'procedure_name': str(data['procedure_name']).strip(),
            'appointment_date': str(data['appointment_date']).strip(),
            'appointment_time': str(data['appointment_time']).strip(),
            'status': str(data.get('status', 'active')).strip(),
            'dentist_id': str(data['dentist_id']).strip()
}

        # Save appointment to DynamoDB
        client.put_item(
            TableName=TABLE_NAME,
            Item=to_ddb(appointment),
            ConditionExpression='attribute_not_exists(a_id)'
        )

        return {
            'statusCode': 200,
            'headers': HEADERS,
            'body': json.dumps({
                'ok': True,
                'message': 'Appointment created successfully',
                'a_id': a_id
            })
        }

    except Exception as e:
        print('appointment save failed:', type(e).__name__, str(e))

        if hasattr(e, 'response'):
            print('AWS ERROR DETAILS:', json.dumps(e.response))

        return {
            'statusCode': 500,
            'headers': HEADERS,
            'body': json.dumps({
                'ok': False,
                'error': 'Failed to create appointment'
            })
        }


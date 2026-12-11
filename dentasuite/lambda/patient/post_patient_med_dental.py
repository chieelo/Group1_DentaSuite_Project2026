import json, uuid, boto3
from datetime import datetime, timezone
from boto3.dynamodb.types import TypeSerializer

client = boto3.client('dynamodb')
ser = TypeSerializer()

HEADERS = {
    'Content-Type': 'application/json',
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type'
}

PATIENT_FIELDS = ['p_name', 'p_gender', 'p_address', 'p_contact',
                  'p_birthday', 'p_civilstatus', 'p_email', 'p_occupation']

MED_TEXT = ['medical_condition', 'serious_illness_details',
            'hospitalization_details', 'current_medications', 'other_allergies']

MED_BOOL = [
    'is_in_good_health', 'under_medical_treatment', 'serious_illness_history',
    'hospitalized_before', 'uses_tobacco',
    'allergy_local_anesthetic', 'allergy_penicillin', 'allergy_sulfa_drugs',
    'allergy_aspirin', 'allergy_latex',
    'is_pregnant', 'is_breastfeeding', 'on_birth_control',
    'has_hypertension', 'has_asthma', 'has_diabetes', 'has_std',
    'has_persistent_cough', 'has_cancer', 'has_heart_disease',
    'has_blood_disease', 'has_lung_disease', 'has_liver_disease',
]


def dental_default(p_id):
    tooth_info = []
    for i in range(1, 33):
        tooth_info.append({
            'p_id': p_id,
            'tooth_no': str(i),
            'is_extraction': False,
            'is_missing': False,
            'is_unerupted': False,
            'top_color': '#FFFFF0',
            'bottom_color': '#FFFFF0',
            'left_color': '#FFFFF0',
            'right_color': '#FFFFF0',
            'center_color': '#FFFFF0',
        })
    return tooth_info

# Possible colors:
# Ivory - put meaning (#FFFFF0)
# Red - put meaning (#FF0000)
# Blue - put meaning (#0000FF)


def to_ddb(d):
    return {k: ser.serialize(v) for k, v in d.items()}


def lambda_handler(event, context):
    try:
        data = json.loads(event['body'])

        if not data.get('p_name') or not data.get('p_birthday'):
            return {'statusCode': 400, 'headers': HEADERS,
                    'body': json.dumps({'ok': False, 'error': 'Name and birthday are required'})}

        p_id = str(uuid.uuid4())
        now = datetime.now(timezone.utc).isoformat()

        patient = {'p_id': p_id, 'p_dateregistered': now,
                   'p_lastvisit': now, 'p_nextvisit': None}
        patient.update({f: data[f].strip() for f in PATIENT_FIELDS
                        if isinstance(data.get(f), str) and data[f].strip()})

        medical = {'p_id': p_id}
        medical.update({f: data[f].strip() for f in MED_TEXT
                        if isinstance(data.get(f), str) and data[f].strip()})
        medical.update({f: bool(data.get(f, False)) for f in MED_BOOL})

        dental = dental_default(p_id)

        items = [
            {'Put': {'TableName': 'patient_records', 'Item': to_ddb(patient),
                     'ConditionExpression': 'attribute_not_exists(p_id)'}},
            {'Put': {'TableName': 'medical_history', 'Item': to_ddb(medical),
                     'ConditionExpression': 'attribute_not_exists(p_id)'}},
        ]
        items += [{'Put': {'TableName': 'dental_records', 'Item': to_ddb(t)}}
                  for t in dental]

        client.transact_write_items(TransactItems=items)
        return {'statusCode': 200, 'headers': HEADERS,
                'body': json.dumps({'ok': True, 'p_id': p_id})}
    except Exception as e:
        print('save failed:', type(e).__name__, str(e))

        if hasattr(e, 'response'):
            print('AWS ERROR DETAILS:', json.dumps(e.response))

        return {
            'statusCode': 500,
            'headers': HEADERS,
            'body': json.dumps({'ok': False})
        }
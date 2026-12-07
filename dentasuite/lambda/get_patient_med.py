import json
import boto3
import logging
from decimal import Decimal

dynamodb = boto3.resource("dynamodb")

patient_table = dynamodb.Table("patient_records")
medical_table = dynamodb.Table("medical_history")

headers = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type",
    "Access-Control-Allow-Methods": "GET, OPTIONS"
}

logger = logging.getLogger()
logger.setLevel(logging.INFO)


def decimal_converter(value):
    if isinstance(value, Decimal):
        if value % 1 == 0:
            return int(value)
        return float(value)

    raise TypeError(f"Type {type(value)} not serializable")


def lambda_handler(event, context):

    if event.get("httpMethod") == "OPTIONS":
        return {
            "statusCode": 200,
            "headers": headers,
            "body": json.dumps({"ok": True})
        }

    try:
        # Retrieve all patient records
        patients = []
        response = patient_table.scan()
        patients.extend(response.get("Items", []))

        while "LastEvaluatedKey" in response:
            response = patient_table.scan(
                ExclusiveStartKey=response["LastEvaluatedKey"]
            )
            patients.extend(response.get("Items", []))

        # Retrieve all medical history records
        medical_records = []
        response = medical_table.scan()
        medical_records.extend(response.get("Items", []))

        while "LastEvaluatedKey" in response:
            response = medical_table.scan(
                ExclusiveStartKey=response["LastEvaluatedKey"]
            )
            medical_records.extend(response.get("Items", []))

        # Match medical history to patients using p_id
        medical_lookup = {
            record["p_id"]: record
            for record in medical_records
            if "p_id" in record
        }

        combined_records = []

        for patient in patients:
            p_id = patient.get("p_id")

            combined_records.append({
                "patient": patient,
                "medical": medical_lookup.get(p_id, {})
            })

        return {
            "statusCode": 200,
            "headers": headers,
            "body": json.dumps({
                "ok": True,
                "patients": combined_records
            }, default=decimal_converter)
        }

    except Exception:
        logger.exception("Error retrieving patient records")

        return {
            "statusCode": 500,
            "headers": headers,
            "body": json.dumps({
                "ok": False,
                "message": "Unable to retrieve patient records"
            })
        }

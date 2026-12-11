import json
import boto3
import logging
from decimal import Decimal

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table("appointments_table")

logger = logging.getLogger()
logger.setLevel(logging.INFO)

headers = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type",
    "Access-Control-Allow-Methods": "GET, OPTIONS"
}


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

    query_params = event.get("queryStringParameters") or {}
    a_id = query_params.get("a_id")

    try:

        # GET ONE APPOINTMENT
        if a_id:

            response = table.get_item(
                Key={"a_id": str(a_id)}
            )

            appointment = response.get("Item")

            if not appointment:
                return {
                    "statusCode": 404,
                    "headers": headers,
                    "body": json.dumps({
                        "ok": False,
                        "message": "Appointment not found"
                    })
                }

            return {
                "statusCode": 200,
                "headers": headers,
                "body": json.dumps({
                    "ok": True,
                    "appointment": appointment
                }, default=decimal_converter)
            }

        # GET ALL APPOINTMENTS
        response = table.scan()

        appointments = response.get("Items", [])

        # Handle pagination
        while "LastEvaluatedKey" in response:
            response = table.scan(
                ExclusiveStartKey=response["LastEvaluatedKey"]
            )

            appointments.extend(response.get("Items", []))

        return {
            "statusCode": 200,
            "headers": headers,
            "body": json.dumps({
                "ok": True,
                "count": len(appointments),
                "appointments": appointments
            }, default=decimal_converter)
        }

    except Exception:
        logger.exception("Error retrieving appointments")

        return {
            "statusCode": 500,
            "headers": headers,
            "body": json.dumps({
                "ok": False,
                "message": "Unable to retrieve appointments"
            })
        }

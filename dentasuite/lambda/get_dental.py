import json
import boto3
import logging
from decimal import Decimal
from boto3.dynamodb.conditions import Key

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table("dental_records")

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
    p_id = query_params.get("p_id")

    if not p_id:
        return {
            "statusCode": 400,
            "headers": headers,
            "body": json.dumps({
                "ok": False,
                "message": "Missing p_id parameter"
            })
        }

    try:
        response = table.query(
            KeyConditionExpression=Key("p_id").eq(p_id)
        )

        teeth = response.get("Items", [])

        # Handle pagination
        while "LastEvaluatedKey" in response:
            response = table.query(
                KeyConditionExpression=Key("p_id").eq(p_id),
                ExclusiveStartKey=response["LastEvaluatedKey"]
            )
            teeth.extend(response.get("Items", []))

        # Sort numerically by tooth number
        teeth.sort(key=lambda x: int(x["tooth_no"]))

        return {
            "statusCode": 200,
            "headers": headers,
            "body": json.dumps({
                "ok": True,
                "p_id": p_id,
                "count": len(teeth),
                "teeth": teeth
            }, default=decimal_converter)
        }

    except Exception:
        logger.exception(
            f"Error retrieving dental records for p_id: {p_id}"
        )

        return {
            "statusCode": 500,
            "headers": headers,
            "body": json.dumps({
                "ok": False,
                "message": "Unable to retrieve dental records"
            })
        }

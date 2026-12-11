import json
import boto3
from boto3.dynamodb.types import TypeDeserializer
from botocore.exceptions import ClientError

# DynamoDB setup
dynamodb = boto3.client("dynamodb")
deserializer = TypeDeserializer()

TABLE_NAME = "procedures_table"

HEADERS = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type",
    "Access-Control-Allow-Methods": "GET,OPTIONS"
}


def from_ddb(data):
    return {
        key: deserializer.deserialize(value)
        for key, value in data.items()
    }


def lambda_handler(event, context):
    try:
        procedures = []
        last_key = None

        # Retrieve all procedure records
        while True:
            scan_params = {
                "TableName": TABLE_NAME,
                "FilterExpression": "procedure_id <> :counter",
                "ExpressionAttributeValues": {
                    ":counter": {"S": "COUNTER"}
                }
            }

            # Continue scanning if there are more records
            if last_key:
                scan_params["ExclusiveStartKey"] = last_key

            response = dynamodb.scan(**scan_params)

            # Convert DynamoDB records into regular Python dictionaries
            for item in response.get("Items", []):
                procedures.append(from_ddb(item))

            last_key = response.get("LastEvaluatedKey")

            if not last_key:
                break

        return {
            "statusCode": 200,
            "headers": HEADERS,
            "body": json.dumps({
                "ok": True,
                "procedures": procedures
            }, default=str)
        }

    except ClientError as e:
        print("DynamoDB error:", e)

        return {
            "statusCode": 500,
            "headers": HEADERS,
            "body": json.dumps({
                "ok": False,
                "message": "Failed to retrieve procedures"
            })
        }

    except Exception as e:
        print("Unexpected error:", e)

        return {
            "statusCode": 500,
            "headers": HEADERS,
            "body": json.dumps({
                "ok": False,
                "message": "Internal server error"
            })
        }

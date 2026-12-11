import json
import boto3
from botocore.exceptions import ClientError

# DynamoDB setup
dynamodb = boto3.client("dynamodb")

TABLE_NAME = "procedures_table"

HEADERS = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type",
    "Access-Control-Allow-Methods": "GET,POST,PATCH,DELETE,OPTIONS"
}


def lambda_handler(event, context):
    try:
        # Get procedure ID from path parameters
        query_parameters = event.get("queryStringParameters") or {}
        procedure_id = query_parameters.get("procedure_id")

        # Validate procedure ID
        if not procedure_id:
            return {
                "statusCode": 400,
                "headers": HEADERS,
                "body": json.dumps({
                    "ok": False,
                    "message": "Procedure ID is required"
                })
            }

        procedure_id = str(procedure_id)

        if procedure_id == "COUNTER":
            return {
                "statusCode": 400,
                "headers": HEADERS,
                "body": json.dumps({
                    "ok": False,
                    "message": "Invalid procedure ID"
                })
            }

        # Delete procedure from DynamoDB
        dynamodb.delete_item(
            TableName=TABLE_NAME,
            Key={
                "procedure_id": {"S": procedure_id}
            },
            ConditionExpression="attribute_exists(procedure_id)"
        )

        return {
            "statusCode": 200,
            "headers": HEADERS,
            "body": json.dumps({
                "ok": True,
                "message": "Procedure deleted successfully",
                "procedure_id": procedure_id
            })
        }

    except ClientError as e:
        print("DynamoDB error:", e)

        if e.response["Error"]["Code"] == "ConditionalCheckFailedException":
            return {
                "statusCode": 404,
                "headers": HEADERS,
                "body": json.dumps({
                    "ok": False,
                    "message": "Procedure not found"
                })
            }

        return {
            "statusCode": 500,
            "headers": HEADERS,
            "body": json.dumps({
                "ok": False,
                "message": "Failed to delete procedure"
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

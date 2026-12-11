import json
import boto3
from boto3.dynamodb.types import TypeSerializer
from botocore.exceptions import ClientError

# DynamoDB setup
dynamodb = boto3.client("dynamodb")
serializer = TypeSerializer()

TABLE_NAME = "procedures_table"

HEADERS = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type",
    "Access-Control-Allow-Methods": "GET,POST,PATCH,DELETE,OPTIONS"
}


def to_ddb(data):
    return {
        key: serializer.serialize(value)
        for key, value in data.items()
    }


def lambda_handler(event, context):
    try:
        # Get request body
        body = event.get("body")

        if not body:
            return {
                "statusCode": 400,
                "headers": HEADERS,
                "body": json.dumps({
                    "ok": False,
                    "message": "Request body is required"
                })
            }

        if isinstance(body, str):
            body = json.loads(body)

        # Get procedure details
        procedure_name = body.get("procedure_name")
        description = body.get("description")
        status = body.get("status", "Active")

        # Validate required fields
        if not procedure_name or not description:
            return {
                "statusCode": 400,
                "headers": HEADERS,
                "body": json.dumps({
                    "ok": False,
                    "message": "Procedure name and description are required"
                })
            }

        # Generate sequential procedure ID
        counter_response = dynamodb.update_item(
            TableName=TABLE_NAME,
            Key={
                "procedure_id": {"S": "COUNTER"}
            },
            UpdateExpression="SET last_id = if_not_exists(last_id, :zero) + :one",
            ExpressionAttributeValues={
                ":zero": {"N": "0"},
                ":one": {"N": "1"}
            },
            ReturnValues="UPDATED_NEW"
        )

        procedure_id = str(
            int(counter_response["Attributes"]["last_id"]["N"])
        )

        # Create procedure record
        procedure = {
            "procedure_id": procedure_id,
            "procedure_name": procedure_name,
            "description": description,
            "status": status
        }

        # Save to DynamoDB
        dynamodb.put_item(
            TableName=TABLE_NAME,
            Item=to_ddb(procedure),
            ConditionExpression="attribute_not_exists(procedure_id)"
        )

        return {
            "statusCode": 200,
            "headers": HEADERS,
            "body": json.dumps({
                "ok": True,
                "message": "Procedure added successfully",
                "procedure": procedure
            })
        }

    except json.JSONDecodeError:
        return {
            "statusCode": 400,
            "headers": HEADERS,
            "body": json.dumps({
                "ok": False,
                "message": "Invalid JSON format"
            })
        }

    except ClientError as e:
        print("DynamoDB error:", e)

        return {
            "statusCode": 500,
            "headers": HEADERS,
            "body": json.dumps({
                "ok": False,
                "message": "Failed to save procedure"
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

import json
import boto3
from boto3.dynamodb.types import TypeSerializer, TypeDeserializer
from botocore.exceptions import ClientError

# DynamoDB setup
dynamodb = boto3.client("dynamodb")
serializer = TypeSerializer()
deserializer = TypeDeserializer()

TABLE_NAME = "procedures_table"

HEADERS = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type",
    "Access-Control-Allow-Methods": "PATCH,OPTIONS"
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

        # Get procedure ID and updates
        procedure_id = body.get("procedure_id")
        updates = body.get("updates")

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

        # Validate updates
        if not isinstance(updates, dict) or not updates:
            return {
                "statusCode": 400,
                "headers": HEADERS,
                "body": json.dumps({
                    "ok": False,
                    "message": "No procedure fields provided for update"
                })
            }

        # Only allow these fields to be updated
        allowed_fields = [
            "procedure_name",
            "description",
            "status"
        ]

        update_expression = []
        expression_attribute_names = {}
        expression_attribute_values = {}

        for field, value in updates.items():

            if field not in allowed_fields:
                return {
                    "statusCode": 400,
                    "headers": HEADERS,
                    "body": json.dumps({
                        "ok": False,
                        "message": f"Invalid field: {field}"
                    })
                }

            if value is None or value == "":
                return {
                    "statusCode": 400,
                    "headers": HEADERS,
                    "body": json.dumps({
                        "ok": False,
                        "message": f"{field} cannot be empty"
                    })
                }

            name_key = f"#{field}"
            value_key = f":{field}"

            update_expression.append(f"{name_key} = {value_key}")

            expression_attribute_names[name_key] = field
            expression_attribute_values[value_key] = serializer.serialize(value)

        # Build update expression
        update_expression = "SET " + ", ".join(update_expression)

        # Update procedure in DynamoDB
        response = dynamodb.update_item(
            TableName=TABLE_NAME,
            Key={
                "procedure_id": {"S": procedure_id}
            },
            UpdateExpression=update_expression,
            ExpressionAttributeNames=expression_attribute_names,
            ExpressionAttributeValues=expression_attribute_values,
            ConditionExpression="attribute_exists(procedure_id)",
            ReturnValues="ALL_NEW"
        )

        # Convert DynamoDB response to regular Python values
        updated_procedure = {
            key: deserializer.deserialize(value)
            for key, value in response["Attributes"].items()
        }

        return {
            "statusCode": 200,
            "headers": HEADERS,
            "body": json.dumps({
                "ok": True,
                "message": "Procedure updated successfully",
                "procedure": updated_procedure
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
                "message": "Failed to update procedure"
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

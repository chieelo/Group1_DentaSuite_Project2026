import json
import boto3
import logging
from botocore.exceptions import ClientError
from boto3.dynamodb.types import TypeSerializer

client = boto3.client("dynamodb")
ser = TypeSerializer()

TABLE = "appointments_table"

# Fields that the frontend is allowed to update
ALLOWED_FIELDS = {
    "first_name",
    "last_name",
    "email",
    "procedure_name",
    "appointment_date",
    "appointment_time",
    "status",
    "dentist_id"
}


def make_response(status, message, extra=None):
    body = {
        "ok": status < 400,
        "message": message
    }

    if extra:
        body.update(extra)

    return {
        "statusCode": status,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Headers": "Content-Type",
            "Access-Control-Allow-Methods": "PATCH, OPTIONS",
            "Cache-Control": "no-store"
        },
        "body": json.dumps(body)
    }


def lambda_handler(event, context):

    # CORS preflight
    method = (
        event.get("httpMethod")
        or event.get("requestContext", {}).get("http", {}).get("method")
    )

    if method == "OPTIONS":
        return make_response(200, "OK")

    try:
        # Read request body
        body = event.get("body") or "{}"

        if isinstance(body, str):
            body = json.loads(body)

        if not isinstance(body, dict):
            return make_response(400, "Invalid request body")

        # Get appointment ID
        a_id = body.get("a_id")

        if (
            isinstance(a_id, bool)
            or not isinstance(a_id, (str, int))
            or not str(a_id).isdigit()
        ):
            return make_response(400, "a_id must be a valid appointment ID")

        a_id = str(a_id)

        # Get fields to update
        updates = body.get("updates")

        if not isinstance(updates, dict) or not updates:
            return make_response(400, "No appointment fields provided for update")

        # Check for invalid fields
        invalid_fields = set(updates.keys()) - ALLOWED_FIELDS

        if invalid_fields:
            return make_response(
                400,
                "Invalid fields: " + ", ".join(sorted(invalid_fields))
            )

        # Validate field values
        for field, value in updates.items():

            if field == "dentist_id":
                if isinstance(value, bool) or not isinstance(value, (str, int)):
                    return make_response(400, "dentist_id must be a string or integer")

                value = str(value).strip()

                if not value:
                    return make_response(400, "dentist_id cannot be empty")

                updates[field] = value

            else:
                if not isinstance(value, str) or not value.strip():
                    return make_response(
                        400,
                        f"{field} must be a non-empty string"
                    )

                updates[field] = value.strip()

        # Build DynamoDB update expression
        expression_names = {}
        expression_values = {}
        update_parts = []

        for index, (field, value) in enumerate(updates.items()):

            name_placeholder = f"#field{index}"
            value_placeholder = f":value{index}"

            expression_names[name_placeholder] = field
            expression_values[value_placeholder] = ser.serialize(value)

            update_parts.append(
                f"{name_placeholder} = {value_placeholder}"
            )

        update_expression = "SET " + ", ".join(update_parts)

        # Update existing appointment
        client.update_item(
            TableName=TABLE,
            Key={
                "a_id": ser.serialize(a_id)
            },
            UpdateExpression=update_expression,
            ExpressionAttributeNames=expression_names,
            ExpressionAttributeValues=expression_values,
            ConditionExpression="attribute_exists(a_id)"
        )

        return make_response(
            200,
            "Appointment updated successfully.",
            {
                "a_id": a_id,
                "updated_fields": list(updates.keys())
            }
        )

    except json.JSONDecodeError:
        return make_response(400, "Invalid JSON")

    except ClientError as error:

        code = error.response["Error"]["Code"]
        msg = error.response["Error"]["Message"]

        print(
            "DYNAMODB ERROR:",
            code,
            json.dumps(error.response, default=str)
        )

        if code == "ConditionalCheckFailedException":
            return make_response(404, "Appointment not found")

        return make_response(500, f"{code}: {msg}")

    except Exception as error:
        print("UPDATE ERROR:", type(error).__name__, str(error))
        return make_response(500, "Unable to update appointment")

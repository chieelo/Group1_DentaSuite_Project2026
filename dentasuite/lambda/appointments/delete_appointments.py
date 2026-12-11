import json
import os
import boto3
from botocore.exceptions import ClientError

table = boto3.resource("dynamodb").Table(
    os.environ.get("TABLE_NAME", "appointments_table")
)

KEY = "a_id"

CORS = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type,Authorization",
    "Access-Control-Allow-Methods": "DELETE,OPTIONS",
}


def resp(code, body):
    return {
        "statusCode": code,
        "headers": CORS,
        "body": json.dumps(body)
    }


def lambda_handler(event, context):

    # Works for both REST API and HTTP API
    method = (
        event.get("httpMethod")
        or event.get("requestContext", {}).get("http", {}).get("method")
    )

    if method == "OPTIONS":
        return resp(200, {"ok": True})

    # Get appointment ID from the URL path
    a_id = (event.get("pathParameters") or {}).get("a_id")

    if not a_id:
        return resp(400, {
            "ok": False,
            "error": "Missing appointment ID in the path"
        })

    a_id = str(a_id)

    try:

        if method == "DELETE":

            table.delete_item(
                Key={KEY: a_id},
                ConditionExpression="attribute_exists(a_id)"
            )

            return resp(200, {
                "ok": True,
                "message": f"Appointment {a_id} deleted successfully"
            })

        return resp(405, {
            "ok": False,
            "error": f"Method {method} not allowed"
        })

    except ClientError as e:

        code = e.response["Error"]["Code"]

        if code == "ConditionalCheckFailedException":
            return resp(404, {
                "ok": False,
                "error": "Appointment not found"
            })

        print("DYNAMODB ERROR:", code, str(e))

        return resp(500, {
            "ok": False,
            "error": code
        })

    except Exception as e:

        print("DELETE ERROR:", type(e).__name__, str(e))

        return resp(500, {
            "ok": False,
            "error": "Unable to delete appointment"
        })

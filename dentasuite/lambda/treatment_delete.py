import json

import boto3
from botocore.exceptions import ClientError

table = boto3.resource("dynamodb").Table("treatment_history")


def make_response(status, message, extra=None):
    body = {"message": message}
    if extra:
        body.update(extra)
    return {
        "statusCode": status,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Headers": "Content-Type,Authorization",
            "Access-Control-Allow-Methods": "DELETE,OPTIONS",
            "Cache-Control": "no-store"
        },
        "body": json.dumps(body, default=str)
    }


def lambda_handler(event, context):
    method = (event.get("httpMethod")
              or event.get("requestContext", {}).get("http", {}).get("method"))
    if method == "OPTIONS":
        return make_response(200, "OK")

    try:
        # t_id from the query string first, then the body
        t_id = (event.get("queryStringParameters") or {}).get("t_id")

        if not t_id:
            body = event.get("body") or "{}"
            if isinstance(body, str):
                body = json.loads(body)
            if isinstance(body, dict):
                t_id = body.get("t_id")

        if not t_id or not isinstance(t_id, str):
            return make_response(400, "t_id is required (query string or body)")

        r = table.delete_item(
            Key={"t_id": t_id},
            ConditionExpression="attribute_exists(t_id)",
            ReturnValues="ALL_OLD",
        )
        return make_response(200, "Treatment deleted successfully.",
                             {"treatment": r.get("Attributes")})

    except json.JSONDecodeError:
        return make_response(400, "Invalid JSON")
    except ClientError as error:
        code = error.response["Error"]["Code"]
        if code == "ConditionalCheckFailedException":
            return make_response(404, "Treatment not found")
        print("DYNAMODB ERROR:", json.dumps(error.response, default=str))
        return make_response(500, "Database error")
    except Exception as error:
        print("DELETE ERROR:", type(error).__name__, str(error))
        return make_response(500, "Unable to delete treatment")
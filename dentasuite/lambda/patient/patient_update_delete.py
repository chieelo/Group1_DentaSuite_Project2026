import json
import os
from decimal import Decimal

import boto3
from botocore.exceptions import ClientError

table = boto3.resource("dynamodb").Table(os.environ.get("TABLE_NAME", "patient_records"))
KEY = "p_id"

CORS = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type,Authorization",
    "Access-Control-Allow-Methods": "PATCH,DELETE,OPTIONS",
}


def _default(o):
    if isinstance(o, Decimal):
        return int(o) if o % 1 == 0 else float(o)
    raise TypeError(f"Not serializable: {type(o)}")


def resp(code, body):
    return {"statusCode": code, "headers": CORS, "body": json.dumps(body, default=_default)}


def lambda_handler(event, context):
    # Works for both REST API (httpMethod) and HTTP API (requestContext.http.method)
    method = event.get("httpMethod") or event.get("requestContext", {}).get("http", {}).get("method")

    if method == "OPTIONS":
        return resp(200, {})

    pid = (event.get("pathParameters") or {}).get("id")
    if not pid:
        return resp(400, {"error": "Missing patient id in the path"})

    try:
        # ---------- PATCH ----------
        if method == "PATCH":
            try:
                body = json.loads(event.get("body") or "{}", parse_float=Decimal)
            except ValueError:
                return resp(400, {"error": "Body must be valid JSON"})

            fields = {k: v for k, v in body.items() if k != KEY and v is not None}
            if not fields:
                return resp(400, {"error": "No fields to update"})

            names = {f"#f{i}": k for i, k in enumerate(fields)}
            values = {f":v{i}": v for i, v in enumerate(fields.values())}
            expr = "SET " + ", ".join(f"#f{i} = :v{i}" for i in range(len(fields)))

            r = table.update_item(
                Key={KEY: pid},
                UpdateExpression=expr,
                ExpressionAttributeNames=names,
                ExpressionAttributeValues=values,
                ConditionExpression="attribute_exists(p_id)",
                ReturnValues="ALL_NEW",
            )
            return resp(200, r["Attributes"])

        # ---------- DELETE ----------
        if method == "DELETE":
            table.delete_item(Key={KEY: pid}, ConditionExpression="attribute_exists(p_id)")
            return resp(200, {"message": f"Patient {pid} deleted"})

        return resp(405, {"error": f"Method {method} not allowed"})

    except ClientError as e:
        code = e.response["Error"]["Code"]
        if code == "ConditionalCheckFailedException":
            return resp(404, {"error": "Patient not found"})
        return resp(500, {"error": code})
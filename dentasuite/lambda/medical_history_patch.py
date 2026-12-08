import json
import boto3
import logging
from decimal import Decimal

dynamodb = boto3.resource("dynamodb")
medical_table = dynamodb.Table("medical_history")

headers = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type, Authorization",
    "Access-Control-Allow-Methods": "PATCH, OPTIONS",
}

logger = logging.getLogger()
logger.setLevel(logging.INFO)


def decimal_converter(value):
    if isinstance(value, Decimal):
        return int(value) if value % 1 == 0 else float(value)
    raise TypeError(f"Type {type(value)} not serializable")


def lambda_handler(event, context):
    if event.get("httpMethod") == "OPTIONS":
        return {
            "statusCode": 200,
            "headers": headers,
            "body": json.dumps({"ok": True}),
        }

    try:
        path_params = event.get("pathParameters") or {}
        raw_body = event.get("body")
        body = (
            json.loads(raw_body, parse_float=Decimal)
            if isinstance(raw_body, str) and raw_body
            else (raw_body or {})
        )

        p_id = path_params.get("p_id") or body.get("p_id")
        if not p_id:
            return {
                "statusCode": 400,
                "headers": headers,
                "body": json.dumps({"ok": False, "message": "Missing p_id"}),
            }

        p_id = str(p_id)

        # Supports both {"medical": {...}} and flat JSON fields
        source = body.get("medical") if isinstance(body.get("medical"), dict) else body
        fields = {k: v for k, v in source.items() if k != "p_id"}

        if not fields:
            return {
                "statusCode": 400,
                "headers": headers,
                "body": json.dumps({"ok": False, "message": "No fields provided to update"}),
            }

        expr_parts = []
        attr_names = {}
        attr_values = {}

        for i, (key, val) in enumerate(fields.items()):
            nk = f"#k{i}"
            vk = f":v{i}"
            expr_parts.append(f"{nk} = {vk}")
            attr_names[nk] = key
            attr_values[vk] = val

        res = medical_table.update_item(
            Key={"p_id": p_id},
            UpdateExpression="SET " + ", ".join(expr_parts),
            ExpressionAttributeNames=attr_names,
            ExpressionAttributeValues=attr_values,
            ReturnValues="ALL_NEW",
        )

        return {
            "statusCode": 200,
            "headers": headers,
            "body": json.dumps({
                "ok": True,
                "message": "Medical history updated successfully",
                "medical": res.get("Attributes"),
            }, default=decimal_converter),
        }

    except Exception:
        logger.exception("Error updating medical history")
        return {
            "statusCode": 500,
            "headers": headers,
            "body": json.dumps({
                "ok": False,
                "message": "Unable to update medical history",
            }),
        }
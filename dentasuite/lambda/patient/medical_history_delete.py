import json
import boto3
import logging

dynamodb = boto3.resource("dynamodb")
medical_table = dynamodb.Table("medical_history")

headers = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "https://dentasuite.s3.ap-southeast-2.amazonaws.com",
    "Access-Control-Allow-Headers": "Content-Type, Authorization",
    "Access-Control-Allow-Methods": "DELETE, OPTIONS",
}

logger = logging.getLogger()
logger.setLevel(logging.INFO)


def lambda_handler(event, context):
    if event.get("httpMethod") == "OPTIONS":
        return {
            "statusCode": 200,
            "headers": headers,
            "body": json.dumps({"ok": True}),
        }

    try:
        path_params = event.get("pathParameters") or {}
        query_params = event.get("queryStringParameters") or {}
        raw_body = event.get("body")
        body = (
            json.loads(raw_body)
            if isinstance(raw_body, str) and raw_body
            else (raw_body or {})
        )

        # Accepts p_id from path (/medical-history/{p_id}), query (?p_id=...), or JSON body
        p_id = path_params.get("p_id") or query_params.get("p_id") or body.get("p_id")

        if not p_id:
            return {
                "statusCode": 400,
                "headers": headers,
                "body": json.dumps({"ok": False, "message": "Missing p_id"}),
            }

        p_id = str(p_id)

        # Check if record exists before deleting
        existing = medical_table.get_item(Key={"p_id": p_id}).get("Item")
        if not existing:
            return {
                "statusCode": 404,
                "headers": headers,
                "body": json.dumps({"ok": False, "message": "Medical history not found"}),
            }

        medical_table.delete_item(Key={"p_id": p_id})

        return {
            "statusCode": 200,
            "headers": headers,
            "body": json.dumps({
                "ok": True,
                "message": "Medical history deleted successfully",
                "p_id": p_id,
            }),
        }

    except Exception:
        logger.exception("Error deleting medical history")
        return {
            "statusCode": 500,
            "headers": headers,
            "body": json.dumps({
                "ok": False,
                "message": "Unable to delete medical history",
            }),
        }
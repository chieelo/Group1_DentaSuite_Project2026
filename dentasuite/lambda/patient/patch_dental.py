import json
import re
import boto3
from botocore.exceptions import ClientError
from boto3.dynamodb.types import TypeSerializer

client = boto3.client("dynamodb")
ser = TypeSerializer()

TABLE = "dental_records"
HEX_COLOR = re.compile(r"^#[0-9A-Fa-f]{6}$")
BOOL_FIELDS = ("is_extraction", "is_missing", "is_unerupted")
COLOR_FIELDS = ("top_color", "bottom_color", "left_color",
                "right_color", "center_color")
ENTRY_KEYS = {"p_id", "tooth_no"} | set(BOOL_FIELDS) | set(COLOR_FIELDS)


def make_response(status, message, extra=None):
    body = {"message": message}
    if extra:
        body.update(extra)
    return {
        "statusCode": status,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Headers": "Content-Type",
            "Access-Control-Allow-Methods": "PATCH,OPTIONS",
            "Cache-Control": "no-store"
        },
        "body": json.dumps(body)
    }


def validate(teeth):
    """Return an error message, or None if the payload is valid."""
    if not isinstance(teeth, list) or len(teeth) != 32:
        return "Expected a list of exactly 32 teeth"

    p_ids = set()
    numbers = set()

    for t in teeth:
        if not isinstance(t, dict) or set(t.keys()) != ENTRY_KEYS:
            return "Each tooth must have exactly: " + ", ".join(sorted(ENTRY_KEYS))

        if not isinstance(t["p_id"], str) or not t["p_id"]:
            return "p_id must be a non-empty string"

        # bool is a subclass of int, so rule it out explicitly
        if (not isinstance(t["tooth_no"], int) or isinstance(t["tooth_no"], bool)
                or not 1 <= t["tooth_no"] <= 32):
            return "tooth_no must be a whole number from 1 to 32"

        if not all(isinstance(t[f], bool) for f in BOOL_FIELDS):
            return "is_extraction, is_missing and is_unerupted must be booleans"

        if not all(isinstance(t[f], str) and HEX_COLOR.match(t[f])
                   for f in COLOR_FIELDS):
            return "Colors must be hex strings like #FFFFF0"

        p_ids.add(t["p_id"])
        numbers.add(t["tooth_no"])

    if len(p_ids) != 1:
        return "All teeth must belong to the same p_id"
    if numbers != set(range(1, 33)):
        return "tooth_no must cover 1 to 32 with no duplicates"

    return None


def lambda_handler(event, context):
    # CORS preflight
    method = (event.get("httpMethod")
              or event.get("requestContext", {}).get("http", {}).get("method"))
    if method == "OPTIONS":
        return make_response(200, "OK")

    try:
        body = event.get("body") or "{}"
        if isinstance(body, str):
            body = json.loads(body)

        if not isinstance(body, dict):
            return make_response(400, "Invalid request body")

        teeth = body.get("teeth")
        error = validate(teeth)
        if error:
            return make_response(400, error)

        p_id = teeth[0]["p_id"]

        items = []
        for t in teeth:
            items.append({
                "Update": {
                    "TableName": TABLE,
                    "Key": {
                        "p_id": ser.serialize(t["p_id"]),
                        "tooth_no": ser.serialize(str(t["tooth_no"])),
                    },
                    "UpdateExpression": (
                        "SET is_extraction = :ext, is_missing = :mis, "
                        "is_unerupted = :un, top_color = :top, "
                        "bottom_color = :bottom, left_color = :left, "
                        "right_color = :right, center_color = :center"
                    ),
                    # only update teeth that already exist (created at patient save)
                    "ConditionExpression": "attribute_exists(p_id)",
                    "ExpressionAttributeValues": {
                        ":ext": ser.serialize(t["is_extraction"]),
                        ":mis": ser.serialize(t["is_missing"]),
                        ":un": ser.serialize(t["is_unerupted"]),
                        ":top": ser.serialize(t["top_color"]),
                        ":bottom": ser.serialize(t["bottom_color"]),
                        ":left": ser.serialize(t["left_color"]),
                        ":right": ser.serialize(t["right_color"]),
                        ":center": ser.serialize(t["center_color"]),
                    },
                }
            })

        client.transact_write_items(TransactItems=items)

        return make_response(200, "Tooth chart updated successfully.",
                             {"p_id": p_id, "updated": len(items)})

    except json.JSONDecodeError:
        return make_response(400, "Invalid JSON")

    except ClientError as error:
        code = error.response["Error"]["Code"]
        msg = error.response["Error"]["Message"]
        print("DYNAMODB ERROR:", code, json.dumps(error.response, default=str))

        if code == "TransactionCanceledException":
            reasons = error.response.get("CancellationReasons", [])
            if any(r.get("Code") == "ConditionalCheckFailed" for r in reasons):
                return make_response(404, "Patient or tooth record not found")

        return make_response(500, f"{code}: {msg}")

    except Exception as error:
        print("UPDATE ERROR:", type(error).__name__, str(error))
        return make_response(500, "Unable to update tooth chart")
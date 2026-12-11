import json
import re
from datetime import datetime, timezone
import boto3
from botocore.exceptions import ClientError

table = boto3.resource("dynamodb").Table("treatment_history")

DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
STATUSES = {"Planned", "Ongoing", "Completed"}
EDITABLE = ("tooth_no", "procedure_name", "description", "treatment_date", "status")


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
            "Access-Control-Allow-Methods": "PATCH,OPTIONS",
            "Cache-Control": "no-store"
        },
        "body": json.dumps(body, default=str)
    }


def validate(u):
    if "tooth_no" in u:
        t = u["tooth_no"]
        if not isinstance(t, int) or isinstance(t, bool) or not 1 <= t <= 32:
            return "tooth_no must be a whole number from 1 to 32"
    if "procedure_name" in u:
        if not isinstance(u["procedure_name"], str) or not u["procedure_name"].strip():
            return "procedure_name cannot be empty"
    if "treatment_date" in u:
        if not isinstance(u["treatment_date"], str) or not DATE.match(u["treatment_date"]):
            return "treatment_date must be in YYYY-MM-DD format"
    if "status" in u and u["status"] not in STATUSES:
        return "status must be Planned, Ongoing or Completed"
    return None


def lambda_handler(event, context):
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

        t_id = body.get("t_id")
        if not t_id or not isinstance(t_id, str):
            return make_response(400, "t_id is required in the request body")

        updates = {k: body[k] for k in EDITABLE if k in body}
        if not updates:
            return make_response(400, "No editable fields provided")

        error = validate(updates)
        if error:
            return make_response(400, error)

        updates["updated_at"] = datetime.now(timezone.utc).isoformat()
        names = {f"#{k}": k for k in updates}
        values = {f":{k}": v for k, v in updates.items()}
        expr = "SET " + ", ".join(f"#{k} = :{k}" for k in updates)

        r = table.update_item(
            Key={"t_id": t_id},
            UpdateExpression=expr,
            ExpressionAttributeNames=names,
            ExpressionAttributeValues=values,
            ConditionExpression="attribute_exists(t_id)",
            ReturnValues="ALL_NEW",
        )
        return make_response(200, "Treatment updated successfully.",
                             {"treatment": r["Attributes"]})

    except json.JSONDecodeError:
        return make_response(400, "Invalid JSON")
    except ClientError as error:
        code = error.response["Error"]["Code"]
        if code == "ConditionalCheckFailedException":
            return make_response(404, "Treatment not found")
        print("DYNAMODB ERROR:", json.dumps(error.response, default=str))
        return make_response(500, "Database error")
    except Exception as error:
        print("PATCH ERROR:", type(error).__name__, str(error))
        return make_response(500, "Unable to update treatment")
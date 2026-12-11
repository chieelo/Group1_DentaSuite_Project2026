import json
import re
import hashlib
import hmac
import secrets
import boto3
from datetime import datetime, timezone
from boto3.dynamodb.conditions import Attr

dynamodb = boto3.resource("dynamodb", region_name="ap-southeast-2")
table = dynamodb.Table("accounts")

headers = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type,Authorization",
    "Access-Control-Allow-Methods": "OPTIONS,PUT,POST",
    "Cache-Control": "no-store"
}


def hash_password(password):
    salt = secrets.token_bytes(16)
    iterations = 600000
    hashed = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), salt, iterations)
    return f"pbkdf2_sha256${iterations}${salt.hex()}${hashed.hex()}"


def verify_password(plain_password, stored_hash):
    try:
        algorithm, iterations, salt_hex, hashed_hex = stored_hash.split("$")
        if algorithm != "pbkdf2_sha256":
            return False
        dk = hashlib.pbkdf2_hmac(
            "sha256",
            plain_password.encode("utf-8"),
            bytes.fromhex(salt_hex),
            int(iterations)
        )
        return hmac.compare_digest(dk.hex(), hashed_hex)
    except Exception:
        return False


def validate_password(password):
    if not 8 <= len(password) <= 128:
        return "Password must be between 8 and 128 characters long."
    if not re.search(r"[0-9]", password):
        return "Password must contain at least 1 number."
    if not re.search(r"[!@#$%^&*(),.?\":{}|<>_\-+=\[\]\\\/;'~`]", password):
        return "Password must contain at least 1 special character."
    if not re.search(r"[A-Z]", password):
        return "Password must contain at least 1 uppercase letter."
    if not re.search(r"[a-z]", password):
        return "Password must contain at least 1 lowercase letter."
    return None


def respond(status_code, success, message):
    return {
        "statusCode": status_code,
        "headers": headers,
        "body": json.dumps({
            "success": success,
            "message": message
        })
    }


def lambda_handler(event, context):
    if event.get("httpMethod") == "OPTIONS":
        return respond(200, True, "")

    try:
        body = json.loads(event["body"]) if isinstance(event.get("body"), str) else (event.get("body") or {})
        username = (body.get("a_username") or body.get("username") or "").strip()
        old_password = body.get("oldPassword")
        new_password = body.get("newPassword")

        if not username or not old_password or not new_password:
            return respond(400, False, "Missing 'a_username', 'oldPassword', or 'newPassword'")

        res = table.scan(FilterExpression=Attr("a_username").eq(username))
        items = res.get("Items", [])

        if not items:
            return respond(404, False, "User not found")

        user = items[0]

        if not verify_password(old_password, user.get("a_password", "")):
            return respond(401, False, "Current password is incorrect")

        if old_password == new_password:
            return respond(400, False, "New password must be different from the current password")

        policy_error = validate_password(new_password)
        if policy_error:
            return respond(400, False, policy_error)

        new_hashed_pw = hash_password(new_password)
        current_time = datetime.now(timezone.utc).isoformat()

        table.update_item(
            Key={"a_id": user["a_id"]},
            UpdateExpression="SET a_password = :new_pw, updatedAt = :updated_at",
            ExpressionAttributeValues={
                ":new_pw": new_hashed_pw,
                ":updated_at": current_time
            }
        )

        return respond(200, True, "Password updated successfully")

    except json.JSONDecodeError:
        return respond(400, False, "Invalid JSON format")
    except Exception as e:
        print("Error:", e)
        return respond(500, False, "Failed to update password")
import json
import logging
import boto3
import hashlib
import secrets
import re

from datetime import datetime, timezone
from boto3.dynamodb.conditions import Attr
from botocore.exceptions import ClientError

logger = logging.getLogger()
logger.setLevel(logging.INFO)

dynamodb = boto3.resource(
    "dynamodb",
    region_name="ap-southeast-2"
)

table = dynamodb.Table("accounts")

ROLES = {
    0: "Admin",
    1: "Dentist",
    2: "Assistant"
}


def response(status_code, data):
    return {
        "statusCode": status_code,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Headers": "Content-Type,Authorization",
            "Access-Control-Allow-Methods": "PUT,OPTIONS",
            "Cache-Control": "no-store"
        },
        "body": json.dumps(data)
    }


def hash_password(password):
    salt = secrets.token_bytes(16)
    iterations = 600000

    hashed = hashlib.pbkdf2_hmac(
        "sha256",
        password.encode("utf-8"),
        salt,
        iterations
    )

    return (
        f"pbkdf2_sha256${iterations}$"
        f"{salt.hex()}${hashed.hex()}"
    )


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


def resolve_account_id(identifier):
    """Finds a_id directly, or falls back to looking up by a_username."""
    direct = table.get_item(
        Key={"a_id": identifier},
        ProjectionExpression="a_id"
    )
    if direct.get("Item"):
        return identifier

    scan_args = {
        "FilterExpression": Attr("a_username").eq(identifier),
        "ProjectionExpression": "a_id"
    }
    while True:
        result = table.scan(**scan_args)
        items = result.get("Items", [])
        if items:
            return items[0]["a_id"]

        last_key = result.get("LastEvaluatedKey")
        if not last_key:
            return None

        scan_args["ExclusiveStartKey"] = last_key


def lambda_handler(event, context):
    if event.get("httpMethod") == "OPTIONS":
        return response(200, {})

    logger.info("Updating staff account")

    try:
        body = event.get("body") or "{}"

        if event.get("isBase64Encoded"):
            return response(400, {
                "success": False,
                "message": "Base64 request bodies are not supported"
            })

        if isinstance(body, str):
            body = json.loads(body)

        if not isinstance(body, dict):
            return response(400, {
                "success": False,
                "message": "Request body must be a JSON object"
            })

        # Get identifier from path parameter (/staff/{a_id}) or body
        path_params = event.get("pathParameters") or {}
        identifier = (
            path_params.get("a_id")
            or path_params.get("identifier")
            or body.pop("a_id", "")
            or ""
        ).strip()

        if not identifier:
            return response(400, {
                "success": False,
                "message": "Missing required parameter: a_id or a_username"
            })

        account_id = resolve_account_id(identifier)
        if not account_id:
            return response(404, {
                "success": False,
                "message": "Staff account not found"
            })

        allowed_fields = {
            "a_username",
            "a_password",
            "a_firstname",
            "a_lastname",
            "a_email",
            "a_contactnumber",
            "a_userlvl",
            "a_status"
        }

        if not body:
            return response(400, {
                "success": False,
                "message": "No fields provided to update"
            })

        if set(body) - allowed_fields:
            return response(400, {
                "success": False,
                "message": "Unknown fields provided"
            })

        updates = {}

        # Validate a_username
        if "a_username" in body:
            if not isinstance(body["a_username"], str):
                return response(400, {"success": False, "message": "a_username must be a string"})
            username = body["a_username"].strip()
            if not re.fullmatch(r"[A-Za-z0-9_.-]{3,50}", username):
                return response(400, {"success": False, "message": "Invalid username format"})

            # Check if another account already uses this username
            scan_args = {"ProjectionExpression": "a_id, a_username"}
            while True:
                result = table.scan(**scan_args)
                for item in result.get("Items", []):
                    if item.get("a_username") == username and item.get("a_id") != account_id:
                        return response(409, {
                            "success": False,
                            "message": "Username already exists"
                        })
                last_key = result.get("LastEvaluatedKey")
                if not last_key:
                    break
                scan_args["ExclusiveStartKey"] = last_key

            updates["a_username"] = username

        # Validate a_password (optional)
        if "a_password" in body:
            if not isinstance(body["a_password"], str):
                return response(400, {"success": False, "message": "a_password must be a string"})
            password = body["a_password"]
            policy_error = validate_password(password)
            if policy_error:
                return response(400, {"success": False, "message": policy_error})
            updates["a_password"] = hash_password(password)

        # Validate a_firstname
        if "a_firstname" in body:
            if not isinstance(body["a_firstname"], str):
                return response(400, {"success": False, "message": "a_firstname must be a string"})
            firstname = body["a_firstname"].strip()
            if not firstname or len(firstname) > 100:
                return response(400, {"success": False, "message": "Invalid first name"})
            updates["a_firstname"] = firstname

        # Validate a_lastname
        if "a_lastname" in body:
            if not isinstance(body["a_lastname"], str):
                return response(400, {"success": False, "message": "a_lastname must be a string"})
            lastname = body["a_lastname"].strip()
            if not lastname or len(lastname) > 100:
                return response(400, {"success": False, "message": "Invalid last name"})
            updates["a_lastname"] = lastname

        # Validate a_email
        if "a_email" in body:
            if not isinstance(body["a_email"], str):
                return response(400, {"success": False, "message": "a_email must be a string"})
            email = body["a_email"].strip().lower()
            if len(email) > 254 or not re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", email):
                return response(400, {"success": False, "message": "Invalid email address"})
            updates["a_email"] = email

        # Validate a_contactnumber
        if "a_contactnumber" in body:
            if not isinstance(body["a_contactnumber"], str):
                return response(400, {"success": False, "message": "a_contactnumber must be a string"})
            contact = body["a_contactnumber"].strip()
            if not re.fullmatch(r"09\d{9}", contact):
                return response(400, {"success": False, "message": "Contact number must be 11 digits starting with 09"})
            updates["a_contactnumber"] = contact

        # Validate a_userlvl
        if "a_userlvl" in body:
            user_level = body["a_userlvl"]
            if type(user_level) is not int or user_level not in ROLES:
                return response(400, {"success": False, "message": "Invalid staff role"})
            updates["a_userlvl"] = user_level

        # Validate a_status
        if "a_status" in body:
            status = body["a_status"]
            if type(status) is not bool:
                return response(400, {"success": False, "message": "Account status must be true or false"})
            updates["a_status"] = status

        # Refresh updatedAt timestamp
        updates["updatedAt"] = datetime.now(timezone.utc).isoformat()

        # Build dynamic UpdateExpression
        expr_parts = []
        expr_names = {}
        expr_values = {}

        for key, value in updates.items():
            expr_parts.append(f"#{key} = :{key}")
            expr_names[f"#{key}"] = key
            expr_values[f":{key}"] = value

        result = table.update_item(
            Key={"a_id": account_id},
            UpdateExpression="SET " + ", ".join(expr_parts),
            ConditionExpression="attribute_exists(a_id)",
            ExpressionAttributeNames=expr_names,
            ExpressionAttributeValues=expr_values,
            ReturnValues="ALL_NEW"
        )

        updated = result.get("Attributes", {})
        user_level = int(updated.get("a_userlvl", -1))

        logger.info("Staff account updated: %s", account_id)

        return response(200, {
            "success": True,
            "message": "Staff account updated successfully",
            "staff": {
                "a_id": updated.get("a_id", ""),
                "a_username": updated.get("a_username", ""),
                "a_firstname": updated.get("a_firstname", ""),
                "a_lastname": updated.get("a_lastname", ""),
                "a_email": updated.get("a_email", ""),
                "a_contactnumber": str(updated.get("a_contactnumber", "")),
                "a_userlvl": user_level,
                "role": ROLES.get(user_level, "Unknown"),
                "a_status": updated.get("a_status", False),
                "createdAt": updated.get("createdAt", ""),
                "updatedAt": updated.get("updatedAt", "")
            }
        })

    except json.JSONDecodeError:
        return response(400, {
            "success": False,
            "message": "Invalid JSON format"
        })

    except ClientError as error:
        logger.exception("DynamoDB error")

        if error.response["Error"]["Code"] == "ConditionalCheckFailedException":
            return response(404, {
                "success": False,
                "message": "Staff account not found"
            })

        return response(500, {
            "success": False,
            "message": "Database operation failed"
        })

    except Exception:
        logger.exception("Failed to update staff")
        return response(500, {
            "success": False,
            "message": "Failed to update staff account"
        })
import json
import logging
import boto3
import uuid
import hashlib
import secrets
import re

from datetime import datetime, timezone
from botocore.exceptions import ClientError

logger = logging.getLogger()
logger.setLevel(logging.INFO)

# DynamoDB connection
dynamodb = boto3.resource("dynamodb")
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
            "Access-Control-Allow-Methods": "POST,OPTIONS",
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


def lambda_handler(event, context):

    logger.info("Creating new staff account")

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

        required_fields = [
            "a_username",
            "a_password",
            "a_firstname",
            "a_lastname",
            "a_email",
            "a_contactnumber",
            "a_userlvl"
        ]

        allowed_fields = set(required_fields) | {"a_status"}

        for field in required_fields:
            if field not in body:
                return response(400, {
                    "success": False,
                    "message": f"Missing required field: {field}"
                })

        if set(body) - allowed_fields:
            return response(400, {
                "success": False,
                "message": "Unknown fields provided"
            })

        # Validate data types
        text_fields = [
            "a_username",
            "a_password",
            "a_firstname",
            "a_lastname",
            "a_email",
            "a_contactnumber"
        ]

        for field in text_fields:
            if not isinstance(body[field], str):
                return response(400, {
                    "success": False,
                    "message": f"{field} must be a string"
                })

        # Extract information
        username = body["a_username"].strip()
        password = body["a_password"]
        firstname = body["a_firstname"].strip()
        lastname = body["a_lastname"].strip()
        email = body["a_email"].strip().lower()
        contact = body["a_contactnumber"].strip()
        user_level = body["a_userlvl"]
        status = body.get("a_status", True)

        # Validate username
        if not re.fullmatch(
            r"[A-Za-z0-9_.-]{3,50}",
            username
        ):
            return response(400, {
                "success": False,
                "message": "Invalid username format"
            })

        # Validate password
        if not 8 <= len(password) <= 128:
            return response(400, {
                "success": False,
                "message": "Password must contain 8-128 characters"
            })

        # Validate names
        if (
            not firstname
            or not lastname
            or len(firstname) > 100
            or len(lastname) > 100
        ):
            return response(400, {
                "success": False,
                "message": "Invalid first or last name"
            })

        # Validate email
        if (
            len(email) > 254
            or not re.fullmatch(
                r"[^@\s]+@[^@\s]+\.[^@\s]+",
                email
            )
        ):
            return response(400, {
                "success": False,
                "message": "Invalid email address"
            })

        # Validate contact number
        if not re.fullmatch(r"09\d{9}", contact):
            return response(400, {
                "success": False,
                "message": "Contact number must be 11 digits starting with 09"
            })

        # Validate assigned role
        if (
            type(user_level) is not int
            or user_level not in ROLES
        ):
            return response(400, {
                "success": False,
                "message": "Invalid staff role"
            })

        # Validate account status
        if type(status) is not bool:
            return response(400, {
                "success": False,
                "message": "Account status must be true or false"
            })

        # Check for duplicate username
        scan_args = {
            "ProjectionExpression": "a_username"
        }

        while True:
            result = table.scan(**scan_args)

            for item in result.get("Items", []):
                if item.get("a_username") == username:
                    return response(409, {
                        "success": False,
                        "message": "Username already exists"
                    })

            last_key = result.get("LastEvaluatedKey")

            if not last_key:
                break

            scan_args["ExclusiveStartKey"] = last_key

        # Generate account ID and timestamps
        account_id = str(uuid.uuid4())

        current_time = datetime.now(
            timezone.utc
        ).isoformat()

        new_staff = {
            "a_id": account_id,
            "a_username": username,
            "a_password": hash_password(password),
            "a_firstname": firstname,
            "a_lastname": lastname,
            "a_email": email,
            "a_contactnumber": contact,
            "a_userlvl": user_level,
            "a_status": status,
            "is_darkmode": False,
            "created_at": current_time,
            "updated_at": current_time
        }

        # Insert into DynamoDB
        table.put_item(
            Item=new_staff,
            ConditionExpression="attribute_not_exists(a_id)"
        )

        logger.info(
            "Staff account created: %s",
            account_id
        )

        return response(201, {
            "success": True,
            "message": "Staff account created successfully",
            "staff": {
                "a_id": account_id,
                "a_username": username,
                "a_firstname": firstname,
                "a_lastname": lastname,
                "a_email": email,
                "a_contactnumber": contact,
                "a_userlvl": user_level,
                "role": ROLES[user_level],
                "a_status": status,
                "is_darkmode": False,
                "created_at": current_time,
                "updated_at": current_time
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
            return response(409, {
                "success": False,
                "message": "Account creation conflict"
            })

        return response(500, {
            "success": False,
            "message": "Database operation failed"
        })

    except Exception:
        logger.exception("Failed to create staff")

        return response(500, {
            "success": False,
            "message": "Failed to create staff account"
        })

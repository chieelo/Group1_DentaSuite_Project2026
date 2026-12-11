import json
import boto3
import hashlib
import hmac
from boto3.dynamodb.conditions import Attr

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table("accounts")


# Verify the password
def verify_password(password, stored_hash):
    try:
        algorithm, iterations, salt, expected = stored_hash.split("$")

        if algorithm != "pbkdf2_sha256":
            return False

        iterations = int(iterations)

        if iterations < 600000 or iterations > 2000000:
            return False

        actual = hashlib.pbkdf2_hmac(
            "sha256",
            password.encode("utf-8"),
            bytes.fromhex(salt),
            iterations
        )

        return hmac.compare_digest(
            actual,
            bytes.fromhex(expected)
        )

    except (ValueError, TypeError, AttributeError):
        return False


def lambda_handler(event, context):

    headers = {
        "Content-Type": "application/json",
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Headers": "Content-Type",
        "Access-Control-Allow-Methods": "POST,OPTIONS",
        "Cache-Control": "no-store"
    }

    try:
        body = json.loads(event.get("body") or "{}")

        username = body.get("a_username", "")
        password = body.get("a_password", "")

        if not isinstance(username, str) or not isinstance(password, str):
            return {
                "statusCode": 400,
                "headers": headers,
                "body": json.dumps({
                    "message": "Invalid input"
                })
            }

        username = username.strip()

        if not username or not password:
            return {
                "statusCode": 400,
                "headers": headers,
                "body": json.dumps({
                    "message": "Username and password are required"
                })
            }

        # Search for username in db
        result = table.scan(
            FilterExpression=Attr("a_username").eq(username)
        )

        users = result.get("Items", [])

        # Check username and password
        for user in users:

            if (
                user.get("a_status") is True
                and verify_password(
                    password,
                    user.get("a_password", "")
                )
            ):

                user_level = int(user.get("a_userlvl", -1))

                roles = {
                    0: "Admin",
                    1: "Dentist",
                    2: "Assistant"
                }

                role = roles.get(user_level, "Unknown")

                return {
                    "statusCode": 200,
                    "headers": headers,
                    "body": json.dumps({
                        "message": "Login successful",
                        "user": {
                            "a_id": user["a_id"],
                            "a_username": user["a_username"],
                            "a_firstname": user.get("a_firstname", ""),
                            "a_lastname": user.get("a_lastname", ""),
                            "a_email": user.get("a_email", ""),
                            "a_contactnumber": str(
                                user.get("a_contactnumber", "")
                            ),
                            "a_status": user.get("a_status"),
                            "a_userlvl": user_level,
                            "role": role,
                            "is_darkmode": user.get("is_darkmode", False)
                        }
                    })
                }

        return {
            "statusCode": 401,
            "headers": headers,
            "body": json.dumps({
                "message": "Invalid username or password"
            })
        }

    except Exception as e:
        print("LOGIN ERROR:", str(e))

        return {
            "statusCode": 500,
            "headers": headers,
            "body": json.dumps({
                "message": "Login service unavailable"
            })
        }

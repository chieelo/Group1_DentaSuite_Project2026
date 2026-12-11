import json
import re
import boto3
from datetime import datetime, timezone
from botocore.exceptions import ClientError

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table("accounts")


def make_response(status, message, user=None):
    body = {"message": message}

    if user is not None:
        body["user"] = user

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


def lambda_handler(event, context):
    try:

        body = event.get("body") or "{}"

        if isinstance(body, str):
            body = json.loads(body)

        if not isinstance(body, dict):
            return make_response(400, "Invalid request body")

        # Only allow these fields
        allowed = {
            "a_id",
            "a_firstname",
            "a_lastname",
            "a_email",
            "a_contactnumber"
        }

        if set(body.keys()) != allowed:
            return make_response(
                400,
                "Invalid or missing account fields"
            )

        account_id = body["a_id"]
        firstname = body["a_firstname"]
        lastname = body["a_lastname"]
        email = body["a_email"]
        contact = body["a_contactnumber"]

        # Validate types
        if not all(
            isinstance(value, str)
            for value in (
                account_id,
                firstname,
                lastname,
                email,
                contact
            )
        ):
            return make_response(
                400,
                "All fields must be strings"
            )

        account_id = account_id.strip()
        firstname = firstname.strip()
        lastname = lastname.strip()
        email = email.strip().lower()
        contact = contact.strip()

        if not account_id or not firstname or not lastname:
            return make_response(
                400,
                "Account ID and names are required"
            )

        if len(firstname) > 100 or len(lastname) > 100:
            return make_response(400, "Name is too long")

        if (
            len(email) > 254
            or not re.fullmatch(
                r"[^@\s]+@[^@\s]+\.[^@\s]+",
                email
            )
        ):
            return make_response(400, "Invalid email")

        if not re.fullmatch(r"09\d{9}", contact):
            return make_response(
                400,
                "Contact must be 11 digits starting with 09"
            )

        # Confirm account exists
        existing = table.get_item(
            Key={"a_id": account_id},
            ConsistentRead=True
        ).get("Item")

        if not existing:
            return make_response(404, "Account not found")

        if existing.get("a_status") is not True:
            return make_response(403, "Account is inactive")

        updated_at = datetime.now(
            timezone.utc
        ).isoformat()

        result = table.update_item(
            Key={"a_id": account_id},
            UpdateExpression=(
                "SET a_firstname = :first, "
                "a_lastname = :last, "
                "a_email = :email, "
                "a_contactnumber = :contact, "
                "updated_at = :updated"
            ),
            ConditionExpression=(
                "attribute_exists(a_id) AND a_status = :active"
            ),
            ExpressionAttributeValues={
                ":first": firstname,
                ":last": lastname,
                ":email": email,
                ":contact": contact,
                ":updated": updated_at,
                ":active": True
            },
            ReturnValues="ALL_NEW"
        )

        updated = result["Attributes"]

        return make_response(
            200,
            "Account updated successfully",
            {
                "a_id": updated["a_id"],
                "a_username": updated.get("a_username", ""),
                "a_firstname": updated.get("a_firstname", ""),
                "a_lastname": updated.get("a_lastname", ""),
                "a_email": updated.get("a_email", ""),
                "a_contactnumber": str(
                    updated.get("a_contactnumber", "")
                ),
                "a_userlvl": int(
                    updated.get("a_userlvl", -1)
                ),
                "a_status": updated.get("a_status")
            }
        )

    except json.JSONDecodeError:
        return make_response(400, "Invalid JSON")

    except ClientError as error:
        code = error.response["Error"]["Code"]
        print("DYNAMODB ERROR:", code)

        if code == "ConditionalCheckFailedException":
            return make_response(
                409,
                "Account unavailable or changed"
            )

        return make_response(
            500,
            "Database error"
        )

    except Exception as error:
        print("UPDATE ERROR:", str(error))
        return make_response(
            500,
            "Unable to update account"
        )

import json
import logging
import boto3

from botocore.exceptions import ClientError

logger = logging.getLogger()
logger.setLevel(logging.INFO)

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table("accounts")

ROLES = {
    0: "Admin",
    1: "Dentist",
    2: "Assistant"
}


def make_response(status, message, user=None):

    body = {"message": message}

    if user is not None:
        body["user"] = user

    return {
        "statusCode": status,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Headers": "Content-Type,Authorization",
            "Access-Control-Allow-Methods": "GET,OPTIONS",
            "Cache-Control": "no-store"
        },
        "body": json.dumps(body)
    }


def lambda_handler(event, context):

    logger.info("Retrieving own account information")

    try:

        if event.get("httpMethod") != "GET":
            return make_response(
                405,
                "Method not allowed"
            )

        params = event.get("queryStringParameters") or {}

        account_id = params.get("a_id")

        if not isinstance(account_id, str):
            return make_response(
                400,
                "Account ID is required"
            )

        account_id = account_id.strip()

        if not account_id:
            return make_response(
                400,
                "Account ID is required"
            )

        result = table.get_item(
            Key={
                "a_id": account_id
            },
            ConsistentRead=True,
            ProjectionExpression=(
                "a_id, a_username, a_firstname, "
                "a_lastname, a_email, a_contactnumber, "
                "a_userlvl, a_status, is_darkmode, "
                "created_at, updated_at"
            )
        )

        user = result.get("Item")

        # Check if account exists
        if not user:
            return make_response(
                404,
                "Account not found"
            )

        # Check if account is active
        if user.get("a_status") is not True:
            return make_response(
                403,
                "Account is inactive"
            )

        # Retrieve user level
        user_level = int(
            user.get("a_userlvl", -1)
        )

        # Return account information
        return make_response(
            200,
            "Account retrieved successfully",
            {
                "a_id": user.get("a_id", ""),
                "a_username": user.get("a_username", ""),
                "a_firstname": user.get("a_firstname", ""),
                "a_lastname": user.get("a_lastname", ""),
                "a_email": user.get("a_email", ""),
                "a_contactnumber": str(
                    user.get("a_contactnumber", "")
                ),
                "a_userlvl": user_level,
                "role": ROLES.get(
                    user_level,
                    "Unknown"
                ),
                "a_status": user.get("a_status", False),
                "is_darkmode": user.get("is_darkmode", False),
                "created_at": user.get("created_at", ""),
                "updated_at": user.get("updated_at", "")
            }
        )

    except ClientError as error:

        logger.exception("DynamoDB error")

        return make_response(
            500,
            "Database error"
        )

    except Exception:

        logger.exception("Failed to retrieve account")

        return make_response(
            500,
            "Unable to retrieve account"
        )

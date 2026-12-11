import json
import logging
import boto3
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
            "Access-Control-Allow-Methods": "GET,OPTIONS",
            "Cache-Control": "no-store"
        },
        "body": json.dumps(data)
    }


def lambda_handler(event, context):
    if event.get("httpMethod") == "OPTIONS":
        return response(200, {})

    logger.info("Searching staff by ID, username, or name")

    try:
        query_params = event.get("queryStringParameters") or {}
        search_term = (
            query_params.get("q")
            or query_params.get("search")
            or query_params.get("name")
            or query_params.get("a_username")
            or query_params.get("a_id")
            or ""
        ).strip().lower()

        if not search_term:
            return response(400, {
                "success": False,
                "message": "Missing search query parameter (e.g., ?q=...)"
            })

        matches = []
        scan_args = {
            "ProjectionExpression": (
                "a_id, a_username, a_firstname, "
                "a_lastname, a_email, a_contactnumber, "
                "a_userlvl, a_status, createdAt, updatedAt"
            )
        }

        while True:
            result = table.scan(**scan_args)

            for item in result.get("Items", []):
                account_id = item.get("a_id", "")
                username = item.get("a_username", "")
                firstname = item.get("a_firstname", "")
                lastname = item.get("a_lastname", "")
                full_name = f"{firstname} {lastname}".strip().lower()

                if (
                    search_term in account_id.lower()
                    or search_term in username.lower()
                    or search_term in firstname.lower()
                    or search_term in lastname.lower()
                    or search_term in full_name
                ):
                    user_level = int(item.get("a_userlvl", -1))
                    matches.append({
                        "a_id": account_id,
                        "a_username": username,
                        "a_firstname": firstname,
                        "a_lastname": lastname,
                        "a_email": item.get("a_email", ""),
                        "a_contactnumber": str(item.get("a_contactnumber", "")),
                        "a_userlvl": user_level,
                        "role": ROLES.get(user_level, "Unknown"),
                        "a_status": item.get("a_status", False),
                        "createdAt": item.get("createdAt", ""),
                        "updatedAt": item.get("updatedAt", "")
                    })

            last_key = result.get("LastEvaluatedKey")
            if not last_key:
                break

            scan_args["ExclusiveStartKey"] = last_key

        matches.sort(
            key=lambda user: (
                user.get("a_firstname", "").lower(),
                user.get("a_lastname", "").lower()
            )
        )

        return response(200, {
            "success": True,
            "message": "Staff search completed",
            "total_results": len(matches),
            "staff": matches
        })

    except ClientError:
        logger.exception("DynamoDB error")
        return response(500, {
            "success": False,
            "message": "Database operation failed"
        })

    except Exception:
        logger.exception("Failed to search staff")
        return response(500, {
            "success": False,
            "message": "Failed to search staff"
        })
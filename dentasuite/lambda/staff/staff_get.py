import json
import logging
import boto3

logger = logging.getLogger()
logger.setLevel(logging.INFO)

# DynamoDB connection
dynamodb = boto3.resource(
    "dynamodb",
    region_name="ap-southeast-2"
)

# Existing DynamoDB table
table = dynamodb.Table("accounts")

# Role mapping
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

    logger.info("Retrieving staff from DynamoDB")

    try:
        staff = []

        # Retrieve staff information
        # Passwords are excluded
        scan_args = {
            "ProjectionExpression": (
                "a_id, a_username, a_firstname, "
                "a_lastname, a_email, a_contactnumber, "
                "a_userlvl, a_status, createdAt, updatedAt"
            )
        }

        # Retrieve all DynamoDB pages
        while True:
            result = table.scan(**scan_args)

            for item in result.get("Items", []):

                user_level = int(
                    item.get("a_userlvl", -1)
                )

                # Format staff information
                staff.append({
                    "a_id": item.get("a_id", ""),
                    "a_username": item.get("a_username", ""),
                    "a_firstname": item.get("a_firstname", ""),
                    "a_lastname": item.get("a_lastname", ""),
                    "a_email": item.get("a_email", ""),
                    "a_contactnumber": str(
                        item.get("a_contactnumber", "")
                    ),
                    "a_userlvl": user_level,
                    "role": ROLES.get(
                        user_level,
                        "Unknown"
                    ),
                    "a_status": item.get(
                        "a_status",
                        False
                    ),
                    "createdAt": item.get(
                        "createdAt",
                        ""
                    ),
                    "updatedAt": item.get(
                        "updatedAt",
                        ""
                    )
                })

            # Check for additional pages
            last_key = result.get(
                "LastEvaluatedKey"
            )

            if not last_key:
                break

            scan_args["ExclusiveStartKey"] = last_key

        # Sort staff alphabetically by username
        staff.sort(
            key=lambda user: str(
                user.get("a_username") or ""
            ).lower()
        )

        return response(200, {
            "success": True,
            "message": "Staff retrieved successfully",
            "total_staff": len(staff),
            "staff": staff
        })

    except Exception:
        logger.exception(
            "Failed to retrieve staff"
        )

        return response(500, {
            "success": False,
            "message": "Failed to retrieve staff"
        })

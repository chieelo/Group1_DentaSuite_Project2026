import json
import logging
import boto3
from boto3.dynamodb.conditions import Attr
from botocore.exceptions import ClientError

logger = logging.getLogger()
logger.setLevel(logging.INFO)

dynamodb = boto3.resource(
    "dynamodb",
    region_name="ap-southeast-2"
)

table = dynamodb.Table("accounts")


def response(status_code, data):
    return {
        "statusCode": status_code,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Headers": "Content-Type,Authorization",
            "Access-Control-Allow-Methods": "DELETE,OPTIONS",
            "Cache-Control": "no-store"
        },
        "body": json.dumps(data)
    }


def resolve_account(identifier):
    """
    Finds a staff account by:
    1. a_id (exact)
    2. a_username (exact)
    3. full name, a_firstname, or a_lastname (case-insensitive)
    Returns (account_id, matches_list)
    """
    # 1. Try direct lookup by a_id
    direct = table.get_item(
        Key={"a_id": identifier},
        ProjectionExpression="a_id"
    )
    if direct.get("Item"):
        return identifier, []

    # 2. Scan for exact a_username or case-insensitive name match
    search_lower = identifier.lower()
    name_matches = []

    scan_args = {
        "ProjectionExpression": "a_id, a_username, a_firstname, a_lastname"
    }

    while True:
        result = table.scan(**scan_args)
        for item in result.get("Items", []):
            # Exact username match
            if item.get("a_username") == identifier:
                return item["a_id"], []

            firstname = item.get("a_firstname", "").strip()
            lastname = item.get("a_lastname", "").strip()
            full_name = f"{firstname} {lastname}".strip().lower()

            if (
                search_lower == full_name
                or search_lower == firstname.lower()
                or search_lower == lastname.lower()
            ):
                name_matches.append({
                    "a_id": item.get("a_id", ""),
                    "a_username": item.get("a_username", ""),
                    "a_firstname": firstname,
                    "a_lastname": lastname
                })

        last_key = result.get("LastEvaluatedKey")
        if not last_key:
            break

        scan_args["ExclusiveStartKey"] = last_key

    if len(name_matches) == 1:
        return name_matches[0]["a_id"], []

    return None, name_matches


def lambda_handler(event, context):
    if event.get("httpMethod") == "OPTIONS":
        return response(200, {})

    logger.info("Deleting staff account")

    try:
        path_params = event.get("pathParameters") or {}
        query_params = event.get("queryStringParameters") or {}

        identifier = (
            path_params.get("a_id")
            or path_params.get("identifier")
            or query_params.get("a_id")
            or query_params.get("a_username")
            or query_params.get("name")
            or ""
        ).strip()

        if not identifier:
            return response(400, {
                "success": False,
                "message": "Missing required parameter: a_id, a_username, or name"
            })

        account_id, multiple_matches = resolve_account(identifier)

        if multiple_matches:
            return response(409, {
                "success": False,
                "message": "Multiple staff accounts match this name. Please delete using a_id or a_username.",
                "matches": multiple_matches
            })

        if not account_id:
            return response(404, {
                "success": False,
                "message": "Staff account not found"
            })

        table.delete_item(
            Key={"a_id": account_id},
            ConditionExpression="attribute_exists(a_id)"
        )

        logger.info("Staff account deleted: %s", account_id)

        return response(200, {
            "success": True,
            "message": "Staff account deleted successfully",
            "a_id": account_id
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
        logger.exception("Failed to delete staff account")
        return response(500, {
            "success": False,
            "message": "Failed to delete staff account"
        })
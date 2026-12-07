import json
import boto3
from boto3.dynamodb.conditions import Key
from botocore.exceptions import ClientError

table = boto3.resource("dynamodb").Table("treatment_history")


def make_response(status, message=None, data=None):
    body = data if data is not None else {"message": message}
    return {
        "statusCode": status,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Headers": "Content-Type,Authorization",
            "Access-Control-Allow-Methods": "GET,OPTIONS",
            "Cache-Control": "no-store"
        },
        "body": json.dumps(body, default=str)
    }


def lambda_handler(event, context):
    method = (event.get("httpMethod")
              or event.get("requestContext", {}).get("http", {}).get("method"))
    if method == "OPTIONS":
        return make_response(200, "OK")

    try:
        path = event.get("pathParameters") or {}
        qs = event.get("queryStringParameters") or {}

        if path.get("t_id"):
            item = table.get_item(Key={"t_id": path["t_id"]}).get("Item")
            if not item:
                return make_response(404, "Treatment not found")
            return make_response(200, data=item)

        if qs.get("p_id"):
            r = table.query(
                IndexName="p_id-index",
                KeyConditionExpression=Key("p_id").eq(qs["p_id"]),
                ScanIndexForward=False,  # newest first
            )
            return make_response(200, data={"treatments": r["Items"], "count": r["Count"]})

        return make_response(400, "Provide a p_id query parameter or a t_id in the path")

    except ClientError as error:
        print("DYNAMODB ERROR:", json.dumps(error.response, default=str))
        return make_response(500, "Database error")
    except Exception as error:
        print("GET ERROR:", type(error).__name__, str(error))
        return make_response(500, "Unable to fetch treatments")
import json, os, boto3, logging
from datetime import datetime, timezone
from boto3.dynamodb.conditions import Key

logger = logging.getLogger()
logger.setLevel(logging.INFO)

dynamodb = boto3.resource("dynamodb")
sns      = boto3.client("sns")
TABLE    = os.environ["ORDERS_TABLE"]
SNS_ARN  = os.environ["SNS_TOPIC_ARN"]


def lambda_handler(event, context):
    method = event.get("httpMethod", "GET")
    if method == "OPTIONS":
        return _resp(200, {})
    if method == "GET":
        return list_pending()
    if method == "POST":
        return submit_review(event)
    return _resp(405, {"error": "Method not allowed"})


def list_pending():
    result = dynamodb.Table(TABLE).query(
        IndexName="status-index",
        KeyConditionExpression=Key("status").eq("PENDING_REVIEW"),
        ScanIndexForward=False,
        Limit=50,
    )
    items = result.get("Items", [])
    return _resp(200, {"orders": items, "count": len(items)})


def submit_review(event):
    try:
        body = json.loads(event.get("body") or "{}")
    except json.JSONDecodeError:
        return _resp(400, {"error": "Invalid JSON body"})

    order_id   = body.get("order_id")
    created_at = body.get("created_at")
    action     = body.get("action")
    note       = (body.get("note") or "").strip()

    if not order_id or not created_at or not action:
        return _resp(400, {"error": "order_id, created_at, and action are required"})

    if action not in ("approve", "reject"):
        return _resp(400, {"error": "action must be 'approve' or 'reject'"})

    table = dynamodb.Table(TABLE)
    resp  = table.get_item(Key={"order_id": order_id, "created_at": created_at})
    order = resp.get("Item")

    if not order:
        return _resp(404, {"error": "Order not found"})

    if order.get("status") != "PENDING_REVIEW":
        return _resp(409, {
            "error": f"Order cannot be reviewed (current status: {order.get('status')})"
        })

    new_status = "CONFIRMED" if action == "approve" else "FAILED"
    reason = note or (
        "Approved by reviewer" if action == "approve" else "Rejected by reviewer"
    )
    now = datetime.now(timezone.utc).isoformat()

    table.update_item(
        Key={"order_id": order_id, "created_at": created_at},
        UpdateExpression=(
            "SET #s = :s, processed_at = :p, process_reason = :r, "
            "reviewed_at = :rv, review_action = :ra"
        ),
        ExpressionAttributeNames={"#s": "status"},
        ExpressionAttributeValues={
            ":s": new_status,
            ":p": now,
            ":r": reason,
            ":rv": now,
            ":ra": action,
        },
    )

    updated = {**order, "status": new_status, "processed_at": now,
               "process_reason": reason, "reviewed_at": now, "review_action": action}

    sns.publish(
        TopicArn=SNS_ARN,
        Subject=f"Order {new_status}: {order_id}",
        Message=json.dumps(updated, default=str),
        MessageAttributes={
            "event_type": {"DataType": "String", "StringValue": f"ORDER_{new_status}"},
            "order_id":   {"DataType": "String", "StringValue": order_id},
        },
    )

    logger.info(f"Order {order_id} {action}d -> {new_status}")
    return _resp(200, {
        "message": f"Order {action}d",
        "order_id": order_id,
        "status": new_status,
        "order": updated,
    })


def _resp(status, body):
    return {
        "statusCode": status,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": "*",
            "Access-Control-Allow-Headers": "Content-Type,Authorization",
            "Access-Control-Allow-Methods": "GET,POST,OPTIONS",
        },
        "body": json.dumps(body, default=str),
    }

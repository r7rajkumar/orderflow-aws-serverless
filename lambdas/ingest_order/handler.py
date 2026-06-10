import json, os, uuid, boto3, logging
from datetime import datetime, timezone

logger = logging.getLogger()
logger.setLevel(logging.INFO)

dynamodb  = boto3.resource("dynamodb")
sqs       = boto3.client("sqs")
TABLE     = os.environ["ORDERS_TABLE"]
QUEUE_URL = os.environ["ORDERS_QUEUE"]


def lambda_handler(event, context):
    method = event.get("httpMethod", "POST")
    if method == "GET":
        return get_orders()

    try:
        body = json.loads(event.get("body") or "{}")
    except json.JSONDecodeError:
        return _resp(400, {"error": "Invalid JSON body"})

    missing = [f for f in ["customer_name", "customer_email", "items"] if not body.get(f)]
    if missing:
        return _resp(400, {"error": f"Missing required fields: {missing}"})

    if not isinstance(body["items"], list) or len(body["items"]) == 0:
        return _resp(400, {"error": "items must be a non-empty list"})

    order_id   = str(uuid.uuid4())
    created_at = datetime.now(timezone.utc).isoformat()
    total      = sum(i.get("price", 0) * i.get("qty", 1) for i in body["items"])

    order = {
        "order_id":       order_id,
        "created_at":     created_at,
        "status":         "PENDING",
        "customer_name":  body["customer_name"],
        "customer_email": body["customer_email"],
        "items":          body["items"],
        "total":          str(round(total, 2)),
        "source":         body.get("source", "api"),
    }

    dynamodb.Table(TABLE).put_item(Item=order)
    logger.info(f"Order {order_id} written PENDING")

    sqs.send_message(QueueUrl=QUEUE_URL, MessageBody=json.dumps(order))
    logger.info(f"Order {order_id} enqueued")

    return _resp(202, {"message": "Order accepted", "order_id": order_id, "status": "PENDING"})


def get_orders():
    result = dynamodb.Table(TABLE).scan(Limit=50)
    items  = sorted(result.get("Items", []), key=lambda x: x["created_at"], reverse=True)
    return _resp(200, {"orders": items, "count": len(items)})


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

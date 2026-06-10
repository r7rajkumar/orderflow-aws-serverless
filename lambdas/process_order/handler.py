import json, os, boto3, logging
from datetime import datetime, timezone

logger = logging.getLogger()
logger.setLevel(logging.INFO)

dynamodb  = boto3.resource("dynamodb")
sns       = boto3.client("sns")
TABLE     = os.environ["ORDERS_TABLE"]
SNS_ARN   = os.environ["SNS_TOPIC_ARN"]


def lambda_handler(event, context):
    """
    Triggered by SQS. Processes each order message.
    Returns batch item failures so SQS only retries failed messages.
    """
    failures = []

    for record in event["Records"]:
        msg_id = record["messageId"]
        try:
            order = json.loads(record["body"])
            result = process(order)
            logger.info(f"Processed {order['order_id']} -> {result['status']}")
        except Exception as e:
            logger.error(f"Failed to process {msg_id}: {e}")
            failures.append({"itemIdentifier": msg_id})

    # Partial batch failure — only failed messages go back to queue
    return {"batchItemFailures": failures}


def process(order):
    """
    Business logic: validate stock, apply rules, decide CONFIRMED or FAILED.
    In a real project this would call inventory APIs, apply discount rules, etc.
    """
    order_id = order["order_id"]
    items    = order.get("items", [])

    # Simulate: orders over $10,000 need manual review
    total = float(order.get("total", 0))
    if total > 10000:
        new_status = "PENDING_REVIEW"
        reason     = "High value order requires manual approval"
    elif any(i.get("qty", 0) > 100 for i in items):
        new_status = "FAILED"
        reason     = "Quantity exceeds single-order limit"
    else:
        new_status = "CONFIRMED"
        reason     = "Order validated successfully"

    now = datetime.now(timezone.utc).isoformat()

    # Update DynamoDB status
    dynamodb.Table(TABLE).update_item(
        Key={"order_id": order_id, "created_at": order["created_at"]},
        UpdateExpression="SET #s = :s, processed_at = :p, process_reason = :r",
        ExpressionAttributeNames={"#s": "status"},
        ExpressionAttributeValues={":s": new_status, ":p": now, ":r": reason},
    )

    # Publish to SNS — triggers save_dynamo, save_s3, notify subscribers
    sns.publish(
        TopicArn  = SNS_ARN,
        Subject   = f"Order {new_status}: {order_id}",
        Message   = json.dumps({**order, "status": new_status, "processed_at": now}),
        MessageAttributes={
            "event_type": {"DataType": "String", "StringValue": f"ORDER_{new_status}"},
            "order_id":   {"DataType": "String", "StringValue": order_id},
        }
    )

    return {"order_id": order_id, "status": new_status}

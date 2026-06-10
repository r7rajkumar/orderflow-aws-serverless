import json, os, boto3, logging
from datetime import datetime, timezone

logger = logging.getLogger()
logger.setLevel(logging.INFO)
s3     = boto3.client("s3")
BUCKET = os.environ["ORDERS_BUCKET"]


def lambda_handler(event, context):
    """Archives raw order payload to S3 with date-partitioned prefix."""
    for record in event["Records"]:
        order    = json.loads(record["Sns"]["Message"])
        order_id = order.get("order_id", "unknown")
        status   = order.get("status", "UNKNOWN")

        # Partition by date: orders/2025/06/09/{order_id}.json
        now    = datetime.now(timezone.utc)
        prefix = f"orders/{now.year}/{now.month:02d}/{now.day:02d}"
        key    = f"{prefix}/{order_id}.json"

        try:
            s3.put_object(
                Bucket      = BUCKET,
                Key         = key,
                Body        = json.dumps(order, default=str),
                ContentType = "application/json",
                Metadata    = {"order_id": order_id, "status": status},
            )
            logger.info(f"S3 archived {order_id} to s3://{BUCKET}/{key}")
        except Exception as e:
            logger.error(f"S3 write failed for {order_id}: {e}")
            raise

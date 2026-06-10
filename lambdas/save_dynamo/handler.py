import json, os, boto3, logging

logger   = logging.getLogger()
logger.setLevel(logging.INFO)
dynamodb = boto3.resource("dynamodb")
TABLE    = os.environ["ORDERS_TABLE"]


def lambda_handler(event, context):
    """Receives SNS notification, upserts final order record in DynamoDB."""
    for record in event["Records"]:
        sns_msg = record["Sns"]
        order   = json.loads(sns_msg["Message"])
        order_id = order.get("order_id", "unknown")

        try:
            dynamodb.Table(TABLE).put_item(
                Item=order,
                ConditionExpression="attribute_exists(order_id)"  # must already exist
            )
            logger.info(f"DynamoDB upserted order {order_id} status={order.get('status')}")
        except dynamodb.meta.client.exceptions.ConditionalCheckFailedException:
            # First time write — put without condition
            dynamodb.Table(TABLE).put_item(Item=order)
            logger.info(f"DynamoDB inserted new order {order_id}")
        except Exception as e:
            logger.error(f"DynamoDB write failed for {order_id}: {e}")
            raise

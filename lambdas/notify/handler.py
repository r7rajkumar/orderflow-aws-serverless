import json, os, boto3, logging

logger = logging.getLogger()
logger.setLevel(logging.INFO)
sns    = boto3.client("sns")


def lambda_handler(event, context):
    """
    Receives SNS events filtered to ORDER_CONFIRMED and ORDER_FAILED.
    In prod: replace with SES for templated emails. For now logs + re-publishes summary.
    """
    for record in event["Records"]:
        sns_msg    = record["Sns"]
        order      = json.loads(sns_msg["Message"])
        order_id   = order.get("order_id")
        status     = order.get("status")
        customer   = order.get("customer_name")
        email      = order.get("customer_email")
        total      = order.get("total")

        if status == "CONFIRMED":
            subject = f"Order confirmed — {order_id}"
            message = (
                f"Hi {customer},\n\n"
                f"Your order {order_id} has been confirmed.\n"
                f"Total: ${total}\n\n"
                f"Thank you for your order!"
            )
        elif status == "FAILED":
            subject = f"Order failed — {order_id}"
            message = (
                f"Hi {customer},\n\n"
                f"Unfortunately your order {order_id} could not be processed.\n"
                f"Reason: {order.get('process_reason', 'Unknown')}\n\n"
                f"Please contact support."
            )
        else:
            logger.info(f"Notify skipping status={status} for {order_id}")
            continue

        # Log the notification (replace with SES send_email in production)
        logger.info(f"NOTIFY to={email} subject='{subject}' order={order_id}")

        # In production you would do:
        # ses = boto3.client("ses")
        # ses.send_email(
        #     Source="noreply@yourcompany.com",
        #     Destination={"ToAddresses": [email]},
        #     Message={"Subject": {"Data": subject}, "Body": {"Text": {"Data": message}}}
        # )

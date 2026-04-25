import boto3
import time
import logging
from models import Transaction

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

class TransactionProducer:
    def __init__(self, stream_name: str, region: str = "us-west-2"):
        self.kinesis = boto3.client("kinesis", region_name=region)
        self.stream_name = stream_name
    
    def send_transaction(self, transaction: Transaction):
        response = self.kinesis.put_record(
            StreamName=self.stream_name,
            Data=transaction.to_json(),
            PartitionKey=transaction.account_id,  # Partition by account for ordering
        )
        return response
    
    def run(self, tps: int = 10, duration_seconds: int = 3600):
        """Generate transactions at a given rate (transactions per second)"""
        logger.info(f"Starting producer: {tps} TPS for {duration_seconds}s")
        count = 0
        start = time.time()
        
        while time.time() - start < duration_seconds:
            batch_start = time.time()
            
            for _ in range(tps):
                txn = Transaction.generate(fraud_probability=0.03)
                self.send_transaction(txn)
                count += 1
            
            # Sleep to maintain rate
            elapsed = time.time() - batch_start
            if elapsed < 1.0:
                time.sleep(1.0 - elapsed)
            
            if count % 100 == 0:
                logger.info(f"Sent {count} transactions")
        
        logger.info(f"Done. Sent {count} total transactions.")

if __name__ == "__main__":
    producer = TransactionProducer(stream_name="finstream-transactions")
    producer.run(tps=10, duration_seconds=300)  # 10 TPS for 5 minutes
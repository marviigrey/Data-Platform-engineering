from dataclasses import dataclass, asdict
from datetime import datetime
from enum import Enum
import random
import uuid
import json

class TransactionType(str, Enum):
    PURCHASE = "purchase"
    TRANSFER = "transfer"
    WITHDRAWAL = "withdrawal"
    DEPOSIT = "deposit"
    REFUND = "refund"

class RiskLevel(str, Enum):
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"
    CRITICAL = "critical"

@dataclass
class Transaction:
    transaction_id: str
    timestamp: str
    account_id: str
    merchant_id: str
    amount: float
    currency: str
    transaction_type: str
    location_country: str
    location_city: str
    device_id: str
    ip_address: str
    is_international: bool
    risk_signals: dict  # velocity, amount anomaly, geo anomaly
    
    @classmethod
    def generate(cls, fraud_probability: float = 0.03):
        """Generate a single realistic transaction"""
        is_fraud = random.random() < fraud_probability
        
        # Normal transactions
        merchants = [
            ("MCH001", "Amazon", "US", "Seattle"),
            ("MCH002", "Walmart", "US", "Dallas"),
            ("MCH003", "Target", "US", "Minneapolis"),
            ("MCH004", "Starbucks", "US", "Chicago"),
            ("MCH005", "Shell Gas", "US", "Houston"),
        ]
        
        # Fraud patterns
        fraud_merchants = [
            ("MCH999", "Unknown Retailer", "NG", "Lagos"),
            ("MCH998", "CryptoExchange", "RO", "Bucharest"),
            ("MCH997", "GiftCardStore", "CN", "Shenzhen"),
        ]
        
        if is_fraud:
            merchant = random.choice(fraud_merchants)
            amount = round(random.uniform(500, 10000), 2)
            risk_signals = {
                "velocity_flag": True,
                "amount_zscore": round(random.uniform(2.5, 5.0), 2),
                "geo_anomaly": True,
                "device_new": True,
            }
        else:
            merchant = random.choice(merchants)
            amount = round(random.uniform(2.50, 250.00), 2)
            risk_signals = {
                "velocity_flag": False,
                "amount_zscore": round(random.uniform(-1.0, 1.5), 2),
                "geo_anomaly": False,
                "device_new": random.random() < 0.05,
            }
        
        return cls(
            transaction_id=str(uuid.uuid4()),
            timestamp=datetime.utcnow().isoformat() + "Z",
            account_id=f"ACC{random.randint(10000, 99999)}",
            merchant_id=merchant[0],
            amount=amount,
            currency="USD",
            transaction_type=random.choice(list(TransactionType)).value,
            location_country=merchant[2],
            location_city=merchant[3],
            device_id=f"DEV{random.randint(1000, 9999)}",
            ip_address=f"{random.randint(1,255)}.{random.randint(0,255)}.{random.randint(0,255)}.{random.randint(0,255)}",
            is_international=(merchant[2] != "US"),
            risk_signals=risk_signals,
        )
    
    def to_json(self):
        return json.dumps(asdict(self))
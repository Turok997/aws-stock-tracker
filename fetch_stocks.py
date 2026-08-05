import os
import json
import urllib.request
from datetime import datetime, timezone
from decimal import Decimal
import boto3

# Initialize DynamoDB resource outside the handler to leverage connection reuse across warm starts
dynamodb = boto3.resource('dynamodb')
TABLE_NAME = os.environ.get('TABLE_NAME', 'DailyStockPrices')
table = dynamodb.Table(TABLE_NAME)

# List of ticker symbols to track (e.g., Lenovo: 0992.HK, BYD: 1211.HK, Shell: SHEL)
TICKERS = ["0992.HK", "1211.HK", "SHEL"]


def fetch_stock_price(ticker: str) -> dict | None:
    """
    Fetch the current market price using Python standard urllib.
    Avoids external dependencies like 'requests' or 'yfinance' to minimize package size.
    """
    url = f"https://query1.finance.yahoo.com/v8/finance/chart/{ticker}?interval=1d&range=1d"
    
    # Adding a standard User-Agent header to prevent HTTP 403 errors
    req = urllib.request.Request(
        url, 
        headers={'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'}
    )
    
    try:
        with urllib.request.urlopen(req, timeout=5) as response:
            data = json.loads(response.read().decode())
            result = data['chart']['result'][0]
            meta = result['meta']
            
            price = meta.get('regularMarketPrice')
            currency = meta.get('currency', 'USD')
            
            return {
                'price': price,
                'currency': currency
            }
    except Exception as e:
        print(f"Error fetching data for ticker {ticker}: {str(e)}")
        return None


def lambda_handler(event, context):
    """
    AWS Lambda handler function executed by EventBridge daily trigger.
    """
    now = datetime.now(timezone.utc)
    today_date = now.strftime('%Y-%m-%d')
    timestamp_iso = now.isoformat()
    
    processed_count = 0
    
    for ticker in TICKERS:
        stock_info = fetch_stock_price(ticker)
        
        if stock_info and stock_info['price'] is not None:
            # Convert float to string first, then Decimal (DynamoDB requirement for numbers)
            price_decimal = Decimal(str(stock_info['price']))
            
            # Save or update daily stock price in DynamoDB
            # Primary Key names must match main.tf (symbol & timestamp)
            table.put_item(
                Item={
                    'symbol': ticker,
                    'timestamp': timestamp_iso,
                    'date': today_date,
                    'price': price_decimal,
                    'currency': stock_info['currency']
                }
            )
            processed_count += 1
            print(f"Successfully stored {ticker}: {price_decimal} {stock_info['currency']}")
            
    return {
        'statusCode': 200,
        'body': json.dumps({
            'message': f"Stock fetch completed. Successfully updated {processed_count}/{len(TICKERS)} tickers.",
            'date': today_date
        })
    }
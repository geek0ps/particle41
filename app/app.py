#!/usr/bin/env python3
"""
SimpleTimeService - A minimal microservice that returns current timestamp and visitor IP.
"""

from flask import Flask, jsonify, request
from datetime import datetime
import os

app = Flask(__name__)


@app.route('/', methods=['GET'])
def get_time_and_ip():
    # Get visitor IP - check for X-Forwarded-For header (from load balancer)
    visitor_ip = request.headers.get('X-Forwarded-For', request.remote_addr)
    
    # If X-Forwarded-For contains multiple IPs (comma-separated), take the first one
    if visitor_ip:
        visitor_ip = visitor_ip.split(',')[0].strip()
    
    # Get current timestamp in ISO 8601 format
    timestamp = datetime.utcnow().isoformat() + 'Z'
    
    return jsonify({
        'timestamp': timestamp,
        'ip': visitor_ip
    })


@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint for load balancer."""
    return jsonify({'status': 'healthy'}), 200


if __name__ == '__main__':
    port = int(os.environ.get('PORT', 8080))
    app.run(host='0.0.0.0', port=port, debug=False)


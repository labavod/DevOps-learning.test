#!/bin/bash

NETWORK="devops-learningtest_default"

NETWORK_ID=$(docker network inspect --format '{{.Id}}' "$NETWORK")
NETWORK_DRIVER=$(docker network inspect --format '{{.Driver}}' "$NETWORK")

BRIDGE="br-${NETWORK_ID:0:12}"

echo "Network: $NETWORK"
echo "Driver: $NETWORK_DRIVER"
echo "Interface: $BRIDGE"

if [ "$NETWORK_DRIVER" = "bridge" ]; then
    echo "Network type is correct"
else
    echo "Unsupported network type"
    exit 1
fi

if  ip link show "$BRIDGE" > /dev/null; then 
    echo "Network interface exists"
else
    echo "Network interface check failed"
    exit 1
fi

if RULES=$(sudo iptables-legacy -S FORWARD); then
    echo "Firewall rules received"
else
    echo "Failed to read firewall rules"
    exit 1
fi

RULE="-A FORWARD -i $BRIDGE -o $BRIDGE -j ACCEPT"

if echo "$RULES" | grep -Fxq -- "$RULE"; then
    echo "Firewall rule already exists"
else
    CHECK_STATUS=$?

    if [ "$CHECK_STATUS" != "1" ]; then
        echo "Failed to check firewall rule"
        exit 1
    fi

    echo "Adding firewall rule"

    if sudo iptables-legacy -I FORWARD 1 -i "$BRIDGE" -o "$BRIDGE" -j ACCEPT; then
        echo "Firewall rule added successfully"
    else
        echo "Failed to add firewall rule"
        exit 1
    fi
fi

if docker compose exec -T web nc -z -w 2 redis 6379; then
    echo "Redis connection successful"
else
    echo "Redis connection failed"
    exit 1
fi
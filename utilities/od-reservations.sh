#!/bin/bash
# On-Demand (OD) Reservations Retry Script
#
# Creates a standard reservation and retries until the desired 
# count is met. It uses an incremental approach to secure 
# capacity as it becomes available.

if [[ "$#" -ne 5 ]]; then
    echo "Usage: $0 <reservation name> <project-id> <zone> \"<machine-type>\" <vm count>"
    echo "Example: $0 my-od-res my-proj us-west4-a \"g4-standard-192\" 3"
    exit 1
fi

set -o pipefail

NAME="$1"
PROJECT="$2"
ZONE="$3"
MACHINE_TYPE="$4"
VM_COUNT="$5"

# --- Logging ---
LOG_FILE="od_${NAME}_$(date +%Y%m%d_%H%M%S).log"
exec > >(tee -a "$LOG_FILE") 2>&1

RETRY_RATE=60
INCREMENT=1

echo "--> Goal: Ensure OD reservation '$NAME' in '$ZONE' has $VM_COUNT instances of type: $MACHINE_TYPE"
echo "--> Logging to: $LOG_FILE"
echo "--> Monitor: watch gcloud compute reservations describe \"$NAME\" --project=\"$PROJECT\" --zone=\"$ZONE\""
echo ""

while true; do
    # Get current status
    CURRENT_COUNT=$(gcloud compute reservations describe "$NAME" --project="$PROJECT" --zone="$ZONE" --format 'get(specificReservation.count)' 2>/dev/null)
    GCLOUD_STATUS=$?

    if [[ $GCLOUD_STATUS -ne 0 ]]; then
        echo "Reservation does not exist. Attempting to create with 1 instance..."
        gcloud compute reservations create "$NAME" \
            --project="$PROJECT" \
            --zone="$ZONE" \
            --machine-type="$MACHINE_TYPE" \
            --vm-count=1 \
            --require-specific-reservation
        
        if [[ $? -eq 0 ]]; then
            echo "--> Successfully created initial reservation."
            continue
        else
            echo "--> Failed to create. Will retry."
        fi

    elif [[ "$CURRENT_COUNT" -lt "$VM_COUNT" ]]; then
        echo "Reservation has $CURRENT_COUNT/$VM_COUNT VMs. Attempting to upsize..."
        NEW_COUNT=$((CURRENT_COUNT + INCREMENT))

        gcloud compute reservations update "$NAME" \
            --project="$PROJECT" \
            --zone="$ZONE" \
            --vm-count="$NEW_COUNT" &>/dev/null
        
        if [[ $? -eq 0 ]]; then
            echo "--> Successfully upsized to $NEW_COUNT."
        else
            echo "--> Failed to upsize. Will retry."
        fi

    else
        echo "✅ Success! Goal of $VM_COUNT met. Current count: $CURRENT_COUNT."
        exit 0
    fi
    
    echo "Retrying in $RETRY_RATE seconds..."
    sleep $RETRY_RATE
done

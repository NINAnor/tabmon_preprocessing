#!/bin/bash

# Wrapper script for cron job to ensure environment variables are available
# This script sources the container environment and runs the preprocessing pipeline

# Log start time
echo "$(date): Starting preprocessing cron job..." >> /var/log/preprocess.log

# Source environment variables from the file created at container startup
if [ -f /app/.env-cron ]; then
    source /app/.env-cron
    echo "$(date): Environment variables loaded from .env-cron" >> /var/log/preprocess.log
else
    echo "$(date): ERROR - .env-cron file not found!" >> /var/log/preprocess.log
    exit 1
fi

# Log environment variables (without sensitive data)
echo "$(date): Environment check - PARQUET_FILE_URL set: $([ -n "$PARQUET_FILE_URL" ] && echo "YES" || echo "NO")" >> /var/log/preprocess.log
echo "$(date): Environment check - USERNAME set: $([ -n "$USERNAME" ] && echo "YES" || echo "NO")" >> /var/log/preprocess.log
echo "$(date): Environment check - BASE_DIR set: $([ -n "$BASE_DIR" ] && echo "YES" || echo "NO")" >> /var/log/preprocess.log

# Change to app directory
cd /app

# Run the preprocessing
echo "$(date): Running preprocessing..." >> /var/log/preprocess.log
/usr/local/bin/uv run python preprocess_all.py >> /var/log/preprocess.log 2>&1

if [ $? -eq 0 ]; then
    echo "$(date): ✅ Preprocessing completed successfully" >> /var/log/preprocess.log
    
    # Run S3 upload
    echo "$(date): Running S3 upload..." >> /var/log/copy_s3.log
    /app/copy_files_to_s3.sh >> /var/log/copy_s3.log 2>&1
    
    if [ $? -eq 0 ]; then
        echo "$(date): ✅ S3 upload completed successfully" >> /var/log/copy_s3.log
        echo "$(date): 🎉 Full cron pipeline completed successfully" >> /var/log/preprocess.log
    else
        echo "$(date): ❌ S3 upload failed" >> /var/log/copy_s3.log
    fi
else
    echo "$(date): ❌ Preprocessing failed" >> /var/log/preprocess.log
fi
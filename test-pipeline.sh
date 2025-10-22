#!/bin/bash

# Test script to run the preprocessing job manually
echo "$(date): Testing preprocessing pipeline..." | tee -a /var/log/preprocess.log

# Set environment variables (same as cron job)
export RCLONE_CONFIG=/run/secrets/tabmon_rclone

# Run the preprocessing
echo "$(date): Running preprocess_all.py..." | tee -a /var/log/preprocess.log
cd /app && /usr/local/bin/uv run python preprocess_all.py >> /var/log/preprocess.log 2>&1

if [ $? -eq 0 ]; then
    echo "$(date): ✅ Preprocessing completed successfully" | tee -a /var/log/preprocess.log
    
    # Run the S3 copy
    echo "$(date): Running copy_files_to_s3.sh..." | tee -a /var/log/copy_s3.log
    /app/copy_files_to_s3.sh >> /var/log/copy_s3.log 2>&1
    
    if [ $? -eq 0 ]; then
        echo "$(date): ✅ S3 copy completed successfully" | tee -a /var/log/copy_s3.log
        echo "$(date): 🎉 Full pipeline test passed!" | tee -a /var/log/preprocess.log
    else
        echo "$(date): ❌ S3 copy failed" | tee -a /var/log/copy_s3.log
        exit 1
    fi
else
    echo "$(date): ❌ Preprocessing failed" | tee -a /var/log/preprocess.log
    exit 1
fi
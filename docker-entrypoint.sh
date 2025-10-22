#!/bin/bash
set -e

# Create log files if they don't exist
touch /var/log/preprocess.log /var/log/copy_s3.log
chmod 644 /var/log/preprocess.log /var/log/copy_s3.log

# Write environment variables to a file that cron can source
cat > /app/.env-cron << EOF
export PARQUET_FILE_URL="${PARQUET_FILE_URL}"
export USERNAME="${USERNAME}"
export PASSWORD="${PASSWORD}"
export BASE_DIR="${BASE_DIR}"
export SITE_CSV_URL="${SITE_CSV_URL}"
export RCLONE_CONFIG="/run/secrets/tabmon_rclone"
EOF

# Apply the cron job from the cron.d file
echo "Installing cron job..."
crontab /etc/cron.d/preprocessing-cron

# Start cron service
service cron start

# Print cron status for debugging
echo "Cron service status:"
service cron status

# Show installed cron jobs
echo "Installed cron jobs:"
crontab -l || echo "No cron jobs installed"

# Show our cron file content
echo "Our cron configuration:"
cat /etc/cron.d/preprocessing-cron

# Keep the container running and show logs
echo "Starting cron daemon and tailing logs..."
echo "Preprocessing logs will appear in /var/log/preprocess.log"
echo "S3 copy logs will appear in /var/log/copy_s3.log"

# Create initial log entries
echo "$(date): Container started, waiting for first cron execution at 6 AM..." >> /var/log/preprocess.log

# Tail logs to keep container running and show output
tail -f /var/log/preprocess.log /var/log/copy_s3.log
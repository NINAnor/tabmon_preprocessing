# TABMON Data Preprocessing Cron Job

This Docker container runs the TABMON data preprocessing pipeline as a daily cron job at 6 AM.

## Setup

1. **Environment Variables**: Copy `.env.example` to `.env` and fill in your values:
   ```bash
   cp .env.example .env
   # Edit .env with your actual credentials and URLs
   ```

2. **RClone Configuration**: Create an `rclone.conf` file with your S3 credentials:
   ```ini
   [nirds3]
   type = s3
   provider = AWS
   access_key_id = your_access_key
   secret_access_key = your_secret_key
   region = your_region
   ```

## Running

### Using Docker Compose 
```bash
docker-compose up -d
```

## Testing

Test the pipeline manually:
```bash
# Copy the test script into running container and execute
docker exec tabmon-preprocessing-cron /bin/bash /app/test-pipeline.sh
```

## Monitoring

View logs:
```bash
# View preprocessing logs
docker exec tabmon-preprocessing-cron tail -f /var/log/preprocess.log

# View S3 copy logs  
docker exec tabmon-preprocessing-cron tail -f /var/log/copy_s3.log

# View both logs
docker logs tabmon-preprocessing-cron
```

## Cron Schedule

The cron job runs daily at 6:00 AM UTC. To modify the schedule, edit the `preprocesscron` file and rebuild the container.

## Pipeline Steps

1. **Data Preprocessing** (`preprocess_all.py`):
   - Generates device statistics
   - Creates picture mappings
   - Produces device status reports
   - Generates recording heatmaps

2. **S3 Upload** (`copy_files_to_s3.sh`):
   - Uploads all generated CSV files to S3
   - Uses rclone for reliable transfers

## Output Files

- `all_device_stats.csv` - Device statistics
- `dataset_stats.csv` - Overall dataset statistics  
- `image_mapping.csv` - Image file mappings
- `device_status.csv` - Device online/offline status
- `recording_matrix.csv` - Recording availability matrix
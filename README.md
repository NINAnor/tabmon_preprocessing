# TABMON Data Preprocessing Cron Job

This Docker container runs the TABMON data preprocessing pipeline as a daily cron job at 6 AM.

## How the Pipeline Works

### Architecture Overview

The pipeline uses a multi-layered approach to handle cron scheduling, environment management, and data processing:

```
Docker Compose (environment variables) 
    ↓
Container Startup (docker-entrypoint.sh)
    ↓ 
Environment File Creation (.env-cron)
    ↓
Cron Scheduler (preprocesscron - runs at 6 AM daily)
    ↓
Wrapper Script (cron-wrapper.sh - loads environment)
    ↓
Python Processing (preprocess_all.py - data processing)
    ↓
S3 Upload (copy_files_to_s3.sh - file transfers)
```

### Component Breakdown

1. **`docker-entrypoint.sh`**: Container initialization script that:
   - Creates log files
   - Exports environment variables from Docker to `.env-cron` file
   - Installs and starts the cron service
   - Keeps container running by tailing logs

2. **`preprocesscron`**: Cron configuration file that:
   - Sets the schedule (`0 6 * * *` = 6 AM daily)
   - Defines the PATH for cron environment
   - Calls the wrapper script

3. **`cron-wrapper.sh`**: Environment bridge script that:
   - Sources environment variables from `.env-cron`
   - Provides detailed logging of each step
   - Executes the Python processing pipeline
   - Handles error reporting and success confirmation

4. **`preprocess_all.py`**: Main Python script that:
   - Loads environment variables using `python-dotenv`
   - Validates all required variables are present
   - Orchestrates all preprocessing functions
   - Generates CSV output files

5. **`copy_files_to_s3.sh`**: Upload script that:
   - Uses rclone with mounted configuration
   - Transfers all generated CSV files to S3
   - Provides upload status logging

### Environment Variable Flow

The pipeline solves the common cron environment problem where scheduled jobs don't inherit container environment variables:

1. **Docker Compose** sets environment variables from `.env` file
2. **Container startup** captures these variables and writes them to `/app/.env-cron`
3. **Cron wrapper** sources this file, making variables available to the Python script
4. **Python script** validates and uses these variables for data processing
5. **RClone** uses the mounted secret for S3 authentication

### Data Processing Flow

1. **Download**: Fetch parquet and CSV data from authenticated URLs
2. **Process**: Generate multiple analysis outputs:
   - Device statistics and performance metrics
   - Site mappings and geographical data
   - Device status monitoring (online/offline)
   - Recording availability heatmaps
3. **Upload**: Transfer all CSV outputs to S3 for downstream consumption

### Logging Strategy

- **Preprocessing logs**: `/var/log/preprocess.log` - Python execution and data processing
- **S3 upload logs**: `/var/log/copy_s3.log` - File transfer operations  
- **Container logs**: Combined output visible via `docker logs`
- **Timestamped entries**: All operations include timestamps for debugging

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

## Troubleshooting

### Common Issues

- **"uv: not found" error**: The cron job uses full paths (`/usr/local/bin/uv`) to avoid PATH issues in the cron environment
- **Missing environment variables**: Ensure your `.env` file is properly configured and mounted
- **RClone errors**: Verify your `rclone.conf` file has the correct S3 credentials

### Debug Commands

```bash
# Check if cron job is installed
docker exec tabmon-preprocessing-cron crontab -l

# Test the pipeline manually
docker exec tabmon-preprocessing-cron /app/test-pipeline.sh

# Check uv is accessible
docker exec tabmon-preprocessing-cron /usr/local/bin/uv --version
```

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
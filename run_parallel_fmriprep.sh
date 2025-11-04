#!/usr/bin/env bash
# run_parallel_fmriprep.sh
# Runs fMRIPrep for all subjects in batch2.json using GNU parallel
# Config: 48 parallel jobs (96 vCPU / 2 cores per subject)
# Updates batch2.json with completion status and creates parallel_fmriprep.log

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BATCH_FILE="${SCRIPT_DIR}/batch2.json"
RUN_SCRIPT="${SCRIPT_DIR}/run_fmriprep.sh"
PARALLEL_LOG="${SCRIPT_DIR}/parallel_fmriprep.log"

chmod +x "$RUN_SCRIPT"

# Extract all subject IDs from batch2.json using Python
echo "Extracting subjects from $BATCH_FILE..." | tee -a "$PARALLEL_LOG"
SUBJECTS=$(uv run python -c "import json; data = json.load(open('$BATCH_FILE')); print('\n'.join(data['subjects'].keys()))")

SUBJECT_COUNT=$(echo "$SUBJECTS" | wc -l)
echo "Found $SUBJECT_COUNT subjects" | tee -a "$PARALLEL_LOG"
echo | tee -a "$PARALLEL_LOG"

# Verify paths exist
DATADIR="/teamspace/studios/this_studio/ADNI_local"
OUTDIR="/teamspace/studios/this_studio/ADNI_fmriprep/output"
WORKROOT="/teamspace/studios/this_studio/ADNI_fmriprep/workdir"
LOGDIR="/teamspace/studios/this_studio/ADNI_fmriprep/logs"
FS_LICENSE="/teamspace/studios/this_studio/ADNI_fmriprep/license.txt"

mkdir -p "$OUTDIR" "$WORKROOT" "$LOGDIR"
echo "Directories ready" | tee -a "$PARALLEL_LOG"
echo | tee -a "$PARALLEL_LOG"

# Function to update batch2.json with completion status
update_subject_status() {
    local subject="$1"
    local status="$2"
    uv run python -c "
import json
import sys
subject = sys.argv[1]
status = sys.argv[2]
batch_file = sys.argv[3]
try:
    with open(batch_file, 'r') as f:
        data = json.load(f)
    if subject in data['subjects']:
        data['subjects'][subject]['fmriprep'] = status
        temp_file = batch_file + '.tmp'
        with open(temp_file, 'w') as f:
            json.dump(data, f, indent=2)
        import os
        os.replace(temp_file, batch_file)
except Exception as e:
    print(f'Error updating {subject}: {e}', file=sys.stderr)
    sys.exit(1)
" "$subject" "$status" "$BATCH_FILE"
}

# Wrapper function to run fMRIPrep and update status
run_with_status_update() {
    local subid="$1"
    local start_time=$(date +%s)
    
    echo "[$(date)] Starting fMRIPrep for $subid" | tee -a "$PARALLEL_LOG"
    
    # Run fMRIPrep
    "$RUN_SCRIPT" "$subid"
    local exit_code=$?
    
    local end_time=$(date +%s)
    local duration=$((end_time - start_time))
    
    [[ $exit_code -eq 0 ]] && status="completed" || status="failed"
    echo "[$(date)] $status: $subid after ${duration}s" | tee -a "$PARALLEL_LOG"
    update_subject_status "$subid" "$status"
    
    return $exit_code
}

# Export function and variables for parallel execution
export -f update_subject_status
export -f run_with_status_update
export BATCH_FILE PARALLEL_LOG RUN_SCRIPT

# Run with GNU parallel: 48 jobs, 2 cores per job = 96 vCPU total
echo "[$(date)] Starting parallel fMRIPrep execution..." | tee -a "$PARALLEL_LOG"
echo "  Jobs: 48 parallel" | tee -a "$PARALLEL_LOG"
echo "  Cores per job: 2" | tee -a "$PARALLEL_LOG"
echo "  Total cores: 96" | tee -a "$PARALLEL_LOG"
echo "  Log directory: $LOGDIR" | tee -a "$PARALLEL_LOG"
echo "  Parallel log: $PARALLEL_LOG" | tee -a "$PARALLEL_LOG"
echo | tee -a "$PARALLEL_LOG"

# Run parallel: -j 48 for 48 jobs, --line-buffer for real-time output
# Similar to: parallel -j 48 ./run_fmriprep.sh {} ::: sub-001 sub-002 ...
echo "$SUBJECTS" | parallel -j 48 --line-buffer --tag --joblog "$LOGDIR/parallel_joblog.log" --resume-failed run_with_status_update {}

echo | tee -a "$PARALLEL_LOG"
echo "[$(date)] Parallel execution completed. Check logs in $LOGDIR" | tee -a "$PARALLEL_LOG"
echo "Job log: $LOGDIR/parallel_joblog.log" | tee -a "$PARALLEL_LOG"
echo "Parallel log: $PARALLEL_LOG" | tee -a "$PARALLEL_LOG"


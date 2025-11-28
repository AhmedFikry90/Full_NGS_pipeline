#!/bin/bash

set -e
set -o pipefail

echo "========================================="
echo "NGS Data Analysis Pipeline"
echo "Dr: Ahmed Fikry El-Sayed"
echo "========================================="

if [ "$#" -lt 1 ]; then
    echo "Usage: $0 <config.yaml> [step]"
    echo "Steps: all, qc, trim, align, post_qc, call, annotate"
    exit 1
fi

CONFIG_FILE=$1
STEP=${2:-all}

source ./scripts/parse_config.sh "$CONFIG_FILE"

mkdir -p "$OUTPUT_DIR"/{qc,trimmed,aligned,variants,annotations,logs}

LOG_FILE="$OUTPUT_DIR/logs/pipeline_$(date +%Y%m%d_%H%M%S).log"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "Starting pipeline at $(date)"
echo "Configuration file: $CONFIG_FILE"
echo "Analysis type: $ANALYSIS_TYPE"
echo "Sample: $SAMPLE_NAME"
echo ""

run_qc() {
    echo "[$(date)] Running initial quality control..."
    bash ./scripts/01_quality_control.sh "$CONFIG_FILE"
}

run_trim() {
    echo "[$(date)] Running read trimming..."
    bash ./scripts/02_trimming.sh "$CONFIG_FILE"
}

run_align() {
    echo "[$(date)] Running alignment..."
    bash ./scripts/03_alignment.sh "$CONFIG_FILE"
}

run_post_qc() {
    echo "[$(date)] Running post-alignment QC..."
    bash ./scripts/04_post_alignment_qc.sh "$CONFIG_FILE"
}

run_call() {
    echo "[$(date)] Running variant calling..."
    bash ./scripts/05_variant_calling.sh "$CONFIG_FILE"
}

run_annotate() {
    echo "[$(date)] Running variant annotation..."
    bash ./scripts/06_annotation.sh "$CONFIG_FILE"
}

case $STEP in
    all)
        run_qc
        run_trim
        run_align
        run_post_qc
        run_call
        run_annotate
        ;;
    qc)
        run_qc
        ;;
    trim)
        run_trim
        ;;
    align)
        run_align
        ;;
    post_qc)
        run_post_qc
        ;;
    call)
        run_call
        ;;
    annotate)
        run_annotate
        ;;
    *)
        echo "Unknown step: $STEP"
        exit 1
        ;;
esac

echo ""
echo "[$(date)] Pipeline completed successfully!"
echo "Results saved to: $OUTPUT_DIR"

python3 ./scripts/generate_report.py "$OUTPUT_DIR" "$SAMPLE_NAME"

echo "========================================="

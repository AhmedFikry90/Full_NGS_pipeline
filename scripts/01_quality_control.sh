#!/bin/bash

set -e
set -o pipefail

CONFIG_FILE=$1
source ./scripts/parse_config.sh "$CONFIG_FILE"

echo "========================================="
echo "Dr: Ahmed Fikry El-Sayed"
echo "Step 1: Initial Quality Control"
echo "========================================="

QC_DIR="$OUTPUT_DIR/qc/raw"
mkdir -p "$QC_DIR"

R1_FILE="$INPUT_DIR/$READ1"
R2_FILE="$INPUT_DIR/$READ2"

if [ ! -f "$R1_FILE" ]; then
    echo "Error: Read 1 file not found: $R1_FILE"
    exit 1
fi

if [ ! -f "$R2_FILE" ]; then
    echo "Error: Read 2 file not found: $R2_FILE"
    exit 1
fi

echo "Running FastQC on raw reads..."
echo "Read 1: $R1_FILE"
echo "Read 2: $R2_FILE"

fastqc \
    -t "$FASTQC_THREADS" \
    -o "$QC_DIR" \
    "$R1_FILE" "$R2_FILE"

echo ""
echo "Running MultiQC to aggregate results..."
multiqc \
    "$QC_DIR" \
    -o "$QC_DIR" \
    -n raw_reads_multiqc_report \
    --force

echo ""
echo "Computing basic statistics..."
python3 ./scripts/compute_fastq_stats.py \
    "$R1_FILE" \
    "$R2_FILE" \
    "$QC_DIR/${SAMPLE_NAME}_raw_stats.json"

echo ""
echo "Quality control completed!"
echo "Results saved to: $QC_DIR"
echo ""

#!/bin/bash

set -e
set -o pipefail

CONFIG_FILE=$1
source ./scripts/parse_config.sh "$CONFIG_FILE"

echo "========================================="
echo "Dr: Ahmed Fikry El-Sayed"
echo "Step 2: Read Trimming and Filtering"
echo "========================================="

TRIM_DIR="$OUTPUT_DIR/trimmed"
QC_DIR="$OUTPUT_DIR/qc/trimmed"
mkdir -p "$TRIM_DIR" "$QC_DIR"

R1_FILE="$INPUT_DIR/$READ1"
R2_FILE="$INPUT_DIR/$READ2"

TRIMMED_R1="$TRIM_DIR/${SAMPLE_NAME}_R1_trimmed.fastq.gz"
TRIMMED_R2="$TRIM_DIR/${SAMPLE_NAME}_R2_trimmed.fastq.gz"
UNPAIRED_R1="$TRIM_DIR/${SAMPLE_NAME}_R1_unpaired.fastq.gz"
UNPAIRED_R2="$TRIM_DIR/${SAMPLE_NAME}_R2_unpaired.fastq.gz"

echo "Trimming reads with fastp..."
echo "Input R1: $R1_FILE"
echo "Input R2: $R2_FILE"
echo "Output R1: $TRIMMED_R1"
echo "Output R2: $TRIMMED_R2"

fastp \
    -i "$R1_FILE" \
    -I "$R2_FILE" \
    -o "$TRIMMED_R1" \
    -O "$TRIMMED_R2" \
    --thread "$FASTQC_THREADS" \
    --qualified_quality_phred "$MIN_BASE_QUALITY" \
    --length_required "$TRIMMOMATIC_MINLEN" \
    --cut_front \
    --cut_tail \
    --cut_window_size 4 \
    --cut_mean_quality 20 \
    --json "$TRIM_DIR/${SAMPLE_NAME}_fastp.json" \
    --html "$TRIM_DIR/${SAMPLE_NAME}_fastp.html" \
    2> "$TRIM_DIR/${SAMPLE_NAME}_fastp.log"

echo ""
echo "Running FastQC on trimmed reads..."

fastqc \
    -t "$FASTQC_THREADS" \
    -o "$QC_DIR" \
    "$TRIMMED_R1" "$TRIMMED_R2"

echo ""
echo "Running MultiQC to aggregate results..."
multiqc \
    "$QC_DIR" \
    -o "$QC_DIR" \
    -n trimmed_reads_multiqc_report \
    --force

echo ""
echo "Computing trimmed read statistics..."
python3 ./scripts/compute_fastq_stats.py \
    "$TRIMMED_R1" \
    "$TRIMMED_R2" \
    "$TRIM_DIR/${SAMPLE_NAME}_trimmed_stats.json"

echo ""
echo "Trimming completed!"
echo "Trimmed reads saved to: $TRIM_DIR"
echo ""

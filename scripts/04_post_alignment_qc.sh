#!/bin/bash

set -e
set -o pipefail

CONFIG_FILE=$1
source ./scripts/parse_config.sh "$CONFIG_FILE"

echo "========================================="
echo "Dr: Ahmed Fikry El-Sayed"
echo "Step 4: Post-Alignment Quality Control"
echo "========================================="

QC_DIR="$OUTPUT_DIR/qc/aligned"
ALIGN_DIR="$OUTPUT_DIR/aligned"
mkdir -p "$QC_DIR"

FINAL_BAM="$ALIGN_DIR/${SAMPLE_NAME}_final.bam"

if [ ! -f "$FINAL_BAM" ]; then
    echo "Error: Final BAM file not found: $FINAL_BAM"
    exit 1
fi

echo "Running Qualimap for BAM quality assessment..."

if [ "$ANALYSIS_TYPE" == "exome" ] || [ "$ANALYSIS_TYPE" == "targeted" ]; then
    FEATURE_OPTION="-gff $TARGET_BED"
else
    FEATURE_OPTION=""
fi

qualimap bamqc \
    -bam "$FINAL_BAM" \
    -outdir "$QC_DIR/qualimap" \
    -nt "$FASTQC_THREADS" \
    $FEATURE_OPTION \
    --java-mem-size="${GATK_MEMORY}"

echo ""
echo "Running Picard CollectMultipleMetrics..."
gatk CollectMultipleMetrics \
    -R "$REFERENCE_GENOME" \
    -I "$FINAL_BAM" \
    -O "$QC_DIR/${SAMPLE_NAME}_multiple_metrics" \
    --VALIDATION_STRINGENCY SILENT

echo ""
echo "Running Picard CollectInsertSizeMetrics..."
gatk CollectInsertSizeMetrics \
    -I "$FINAL_BAM" \
    -O "$QC_DIR/${SAMPLE_NAME}_insert_size_metrics.txt" \
    -H "$QC_DIR/${SAMPLE_NAME}_insert_size_histogram.pdf" \
    --VALIDATION_STRINGENCY SILENT

echo ""
if [ "$ANALYSIS_TYPE" == "exome" ] || [ "$ANALYSIS_TYPE" == "targeted" ]; then
    echo "Calculating coverage statistics for target regions..."

    gatk CollectHsMetrics \
        -R "$REFERENCE_GENOME" \
        -I "$FINAL_BAM" \
        -O "$QC_DIR/${SAMPLE_NAME}_hs_metrics.txt" \
        --BAIT_INTERVALS "$TARGET_INTERVALS" \
        --TARGET_INTERVALS "$TARGET_INTERVALS" \
        --VALIDATION_STRINGENCY SILENT

    echo ""
    echo "Computing per-base coverage depth..."
    bedtools coverage \
        -a "$TARGET_BED" \
        -b "$FINAL_BAM" \
        -hist \
        > "$QC_DIR/${SAMPLE_NAME}_coverage_histogram.txt"

    samtools depth \
        -b "$TARGET_BED" \
        "$FINAL_BAM" \
        > "$QC_DIR/${SAMPLE_NAME}_depth.txt"

    python3 ./scripts/analyze_coverage.py \
        "$QC_DIR/${SAMPLE_NAME}_depth.txt" \
        "$QC_DIR/${SAMPLE_NAME}_coverage_summary.json"
else
    echo "Computing genome-wide coverage..."
    samtools depth "$FINAL_BAM" > "$QC_DIR/${SAMPLE_NAME}_depth.txt"

    python3 ./scripts/analyze_coverage.py \
        "$QC_DIR/${SAMPLE_NAME}_depth.txt" \
        "$QC_DIR/${SAMPLE_NAME}_coverage_summary.json"
fi

echo ""
echo "Running MultiQC to aggregate all QC results..."
multiqc \
    "$OUTPUT_DIR" \
    -o "$QC_DIR" \
    -n final_multiqc_report \
    --force

echo ""
echo "Post-alignment QC completed!"
echo "Results saved to: $QC_DIR"
echo ""

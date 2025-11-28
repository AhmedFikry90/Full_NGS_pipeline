#!/bin/bash

set -e
set -o pipefail

CONFIG_FILE=$1
source ./scripts/parse_config.sh "$CONFIG_FILE"

echo "========================================="
echo "Dr: Ahmed Fikry El-Sayed"
echo "Step 3: Read Alignment"
echo "========================================="

ALIGN_DIR="$OUTPUT_DIR/aligned"
mkdir -p "$ALIGN_DIR"

TRIMMED_R1="$OUTPUT_DIR/trimmed/${SAMPLE_NAME}_R1_trimmed.fastq.gz"
TRIMMED_R2="$OUTPUT_DIR/trimmed/${SAMPLE_NAME}_R2_trimmed.fastq.gz"

SAM_FILE="$ALIGN_DIR/${SAMPLE_NAME}.sam"
BAM_FILE="$ALIGN_DIR/${SAMPLE_NAME}.bam"
SORTED_BAM="$ALIGN_DIR/${SAMPLE_NAME}_sorted.bam"
DEDUP_BAM="$ALIGN_DIR/${SAMPLE_NAME}_dedup.bam"
RECAL_TABLE="$ALIGN_DIR/${SAMPLE_NAME}_recal_data.table"
FINAL_BAM="$ALIGN_DIR/${SAMPLE_NAME}_final.bam"

echo "Checking reference genome index..."
if [ ! -f "${REFERENCE_GENOME}.bwt" ]; then
    echo "BWA index not found. Creating index..."
    bwa index "$REFERENCE_GENOME"
fi

if [ ! -f "$REFERENCE_INDEX" ]; then
    echo "Reference index not found. Creating index..."
    samtools faidx "$REFERENCE_GENOME"
fi

if [ ! -f "$REFERENCE_DICT" ]; then
    echo "Reference dictionary not found. Creating dictionary..."
    gatk CreateSequenceDictionary -R "$REFERENCE_GENOME"
fi

echo ""
echo "Aligning reads with BWA-MEM..."
echo "Reference: $REFERENCE_GENOME"
echo "Read 1: $TRIMMED_R1"
echo "Read 2: $TRIMMED_R2"

READ_GROUP="@RG\tID:${SAMPLE_NAME}\tSM:${SAMPLE_NAME}\tPL:${PLATFORM}\tLB:${LIBRARY}"

bwa mem \
    -t "$BWA_THREADS" \
    -R "$READ_GROUP" \
    "$REFERENCE_GENOME" \
    "$TRIMMED_R1" \
    "$TRIMMED_R2" \
    > "$SAM_FILE"

echo ""
echo "Converting SAM to BAM and sorting..."
samtools view \
    -@ "$BWA_THREADS" \
    -b \
    -o "$BAM_FILE" \
    "$SAM_FILE"

samtools sort \
    -@ "$BWA_THREADS" \
    -o "$SORTED_BAM" \
    "$BAM_FILE"

samtools index "$SORTED_BAM"

rm "$SAM_FILE" "$BAM_FILE"

echo ""
echo "Marking duplicates with Picard..."
gatk MarkDuplicates \
    -I "$SORTED_BAM" \
    -O "$DEDUP_BAM" \
    -M "$ALIGN_DIR/${SAMPLE_NAME}_dedup_metrics.txt" \
    --CREATE_INDEX true \
    --VALIDATION_STRINGENCY SILENT

echo ""
echo "Base Quality Score Recalibration (BQSR)..."

if [ "$ANALYSIS_TYPE" == "exome" ] || [ "$ANALYSIS_TYPE" == "targeted" ]; then
    INTERVAL_OPTION="-L $TARGET_INTERVALS"
else
    INTERVAL_OPTION=""
fi

gatk BaseRecalibrator \
    -R "$REFERENCE_GENOME" \
    -I "$DEDUP_BAM" \
    --known-sites "$KNOWN_SITES_DBSNP" \
    --known-sites "$KNOWN_SITES_INDELS" \
    --known-sites "$KNOWN_SITES_1000G" \
    -O "$RECAL_TABLE" \
    $INTERVAL_OPTION

gatk ApplyBQSR \
    -R "$REFERENCE_GENOME" \
    -I "$DEDUP_BAM" \
    --bqsr-recal-file "$RECAL_TABLE" \
    -O "$FINAL_BAM" \
    $INTERVAL_OPTION

samtools index "$FINAL_BAM"

echo ""
echo "Computing alignment statistics..."
samtools flagstat "$FINAL_BAM" > "$ALIGN_DIR/${SAMPLE_NAME}_flagstat.txt"
samtools stats "$FINAL_BAM" > "$ALIGN_DIR/${SAMPLE_NAME}_stats.txt"

echo ""
echo "Alignment completed!"
echo "Final BAM file: $FINAL_BAM"
echo ""

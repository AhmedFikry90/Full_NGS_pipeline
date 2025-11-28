#!/bin/bash

set -e
set -o pipefail

CONFIG_FILE=$1
source ./scripts/parse_config.sh "$CONFIG_FILE"

echo "========================================="
echo "Dr: Ahmed Fikry El-Sayed"
echo "Step 5: Variant Calling"
echo "========================================="

VAR_DIR="$OUTPUT_DIR/variants"
ALIGN_DIR="$OUTPUT_DIR/aligned"
mkdir -p "$VAR_DIR"

FINAL_BAM="$ALIGN_DIR/${SAMPLE_NAME}_final.bam"
RAW_VCF="$VAR_DIR/${SAMPLE_NAME}_raw_variants.vcf.gz"
RAW_SNP_VCF="$VAR_DIR/${SAMPLE_NAME}_raw_snps.vcf.gz"
RAW_INDEL_VCF="$VAR_DIR/${SAMPLE_NAME}_raw_indels.vcf.gz"
FILTERED_SNP_VCF="$VAR_DIR/${SAMPLE_NAME}_filtered_snps.vcf.gz"
FILTERED_INDEL_VCF="$VAR_DIR/${SAMPLE_NAME}_filtered_indels.vcf.gz"
FINAL_VCF="$VAR_DIR/${SAMPLE_NAME}_final_variants.vcf.gz"

if [ ! -f "$FINAL_BAM" ]; then
    echo "Error: Final BAM file not found: $FINAL_BAM"
    exit 1
fi

echo "Calling variants with GATK HaplotypeCaller..."

if [ "$ANALYSIS_TYPE" == "exome" ] || [ "$ANALYSIS_TYPE" == "targeted" ]; then
    INTERVAL_OPTION="-L $TARGET_INTERVALS"
else
    INTERVAL_OPTION=""
fi

gatk HaplotypeCaller \
    -R "$REFERENCE_GENOME" \
    -I "$FINAL_BAM" \
    -O "$RAW_VCF" \
    $INTERVAL_OPTION \
    --native-pair-hmm-threads "$BWA_THREADS" \
    --standard-min-confidence-threshold-for-calling 30.0

echo ""
echo "Selecting SNPs..."
gatk SelectVariants \
    -R "$REFERENCE_GENOME" \
    -V "$RAW_VCF" \
    -O "$RAW_SNP_VCF" \
    --select-type-to-include SNP

echo ""
echo "Selecting INDELs..."
gatk SelectVariants \
    -R "$REFERENCE_GENOME" \
    -V "$RAW_VCF" \
    -O "$RAW_INDEL_VCF" \
    --select-type-to-include INDEL

echo ""
echo "Filtering SNPs..."
gatk VariantFiltration \
    -R "$REFERENCE_GENOME" \
    -V "$RAW_SNP_VCF" \
    -O "$FILTERED_SNP_VCF" \
    --filter-name "QD_filter" --filter-expression "QD < 2.0" \
    --filter-name "FS_filter" --filter-expression "FS > 60.0" \
    --filter-name "MQ_filter" --filter-expression "MQ < 40.0" \
    --filter-name "SOR_filter" --filter-expression "SOR > 3.0" \
    --filter-name "MQRankSum_filter" --filter-expression "MQRankSum < -12.5" \
    --filter-name "ReadPosRankSum_filter" --filter-expression "ReadPosRankSum < -8.0"

echo ""
echo "Filtering INDELs..."
gatk VariantFiltration \
    -R "$REFERENCE_GENOME" \
    -V "$RAW_INDEL_VCF" \
    -O "$FILTERED_INDEL_VCF" \
    --filter-name "QD_filter" --filter-expression "QD < 2.0" \
    --filter-name "FS_filter" --filter-expression "FS > 200.0" \
    --filter-name "SOR_filter" --filter-expression "SOR > 10.0" \
    --filter-name "ReadPosRankSum_filter" --filter-expression "ReadPosRankSum < -20.0"

echo ""
echo "Merging filtered variants..."
gatk MergeVcfs \
    -I "$FILTERED_SNP_VCF" \
    -I "$FILTERED_INDEL_VCF" \
    -O "$FINAL_VCF"

tabix -p vcf "$FINAL_VCF"

echo ""
echo "Extracting PASS variants..."
bcftools view \
    -f PASS \
    "$FINAL_VCF" \
    -O z \
    -o "$VAR_DIR/${SAMPLE_NAME}_pass_variants.vcf.gz"

tabix -p vcf "$VAR_DIR/${SAMPLE_NAME}_pass_variants.vcf.gz"

echo ""
echo "Computing variant statistics..."
bcftools stats "$FINAL_VCF" > "$VAR_DIR/${SAMPLE_NAME}_variant_stats.txt"

rtg vcfstats "$FINAL_VCF" > "$VAR_DIR/${SAMPLE_NAME}_vcfstats.txt"

python3 ./scripts/parse_vcf_stats.py \
    "$VAR_DIR/${SAMPLE_NAME}_variant_stats.txt" \
    "$VAR_DIR/${SAMPLE_NAME}_variant_summary.json"

echo ""
echo "Variant calling completed!"
echo "Final VCF: $FINAL_VCF"
echo "PASS variants: $VAR_DIR/${SAMPLE_NAME}_pass_variants.vcf.gz"
echo ""

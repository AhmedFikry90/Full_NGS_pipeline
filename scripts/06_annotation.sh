#!/bin/bash

set -e
set -o pipefail

CONFIG_FILE=$1
source ./scripts/parse_config.sh "$CONFIG_FILE"

echo "========================================="
echo "Dr: Ahmed Fikry El-Sayed"
echo "Step 6: Variant Annotation"
echo "========================================="

VAR_DIR="$OUTPUT_DIR/variants"
ANNOT_DIR="$OUTPUT_DIR/annotations"
mkdir -p "$ANNOT_DIR"

FINAL_VCF="$VAR_DIR/${SAMPLE_NAME}_final_variants.vcf.gz"
PASS_VCF="$VAR_DIR/${SAMPLE_NAME}_pass_variants.vcf.gz"

if [ ! -f "$PASS_VCF" ]; then
    echo "Error: PASS variants VCF not found: $PASS_VCF"
    exit 1
fi

echo "Method 1: Annotating with ANNOVAR..."

gunzip -c "$PASS_VCF" > "$ANNOT_DIR/${SAMPLE_NAME}_pass_variants.vcf"

table_annovar.pl \
    "$ANNOT_DIR/${SAMPLE_NAME}_pass_variants.vcf" \
    "$ANNOVAR_DB" \
    -buildver hg38 \
    -out "$ANNOT_DIR/${SAMPLE_NAME}_annovar" \
    -remove \
    -protocol "$ANNOVAR_PROTOCOLS" \
    -operation "$ANNOVAR_OPERATIONS" \
    -nastring . \
    -vcfinput \
    -polish

echo ""
echo "Method 2: Annotating with SnpEff..."

snpEff -Xmx"${GATK_MEMORY}" \
    -v hg38 \
    -stats "$ANNOT_DIR/${SAMPLE_NAME}_snpEff_summary.html" \
    "$PASS_VCF" \
    > "$ANNOT_DIR/${SAMPLE_NAME}_snpEff.vcf"

bgzip "$ANNOT_DIR/${SAMPLE_NAME}_snpEff.vcf"
tabix -p vcf "$ANNOT_DIR/${SAMPLE_NAME}_snpEff.vcf.gz"

echo ""
echo "Method 3: Adding dbSNP annotations..."

bcftools annotate \
    -a "$KNOWN_SITES_DBSNP" \
    -c ID \
    "$PASS_VCF" \
    -O z \
    -o "$ANNOT_DIR/${SAMPLE_NAME}_dbsnp_annotated.vcf.gz"

tabix -p vcf "$ANNOT_DIR/${SAMPLE_NAME}_dbsnp_annotated.vcf.gz"

echo ""
echo "Filtering for clinically relevant variants..."

python3 ./scripts/filter_clinical_variants.py \
    "$ANNOT_DIR/${SAMPLE_NAME}_annovar.hg38_multianno.txt" \
    "$ANNOT_DIR/${SAMPLE_NAME}_clinical_variants.tsv"

echo ""
echo "Creating variant summary reports..."

python3 ./scripts/create_variant_report.py \
    "$ANNOT_DIR/${SAMPLE_NAME}_annovar.hg38_multianno.txt" \
    "$ANNOT_DIR/${SAMPLE_NAME}_variant_report.html"

echo ""
echo "Prioritizing variants by pathogenicity..."

python3 ./scripts/prioritize_variants.py \
    "$ANNOT_DIR/${SAMPLE_NAME}_annovar.hg38_multianno.txt" \
    "$ANNOT_DIR/${SAMPLE_NAME}_prioritized_variants.tsv"

echo ""
echo "Converting annotations to JSON format..."

python3 ./scripts/convert_annovar_to_json.py \
    "$ANNOT_DIR/${SAMPLE_NAME}_annovar.hg38_multianno.txt" \
    "$ANNOT_DIR/${SAMPLE_NAME}_annotations.json"

rm -f "$ANNOT_DIR/${SAMPLE_NAME}_pass_variants.vcf"

echo ""
echo "Annotation completed!"
echo "Results saved to: $ANNOT_DIR"
echo ""
echo "Key output files:"
echo "  - ANNOVAR annotations: ${SAMPLE_NAME}_annovar.hg38_multianno.txt"
echo "  - SnpEff annotations: ${SAMPLE_NAME}_snpEff.vcf.gz"
echo "  - Clinical variants: ${SAMPLE_NAME}_clinical_variants.tsv"
echo "  - Prioritized variants: ${SAMPLE_NAME}_prioritized_variants.tsv"
echo "  - HTML report: ${SAMPLE_NAME}_variant_report.html"
echo ""

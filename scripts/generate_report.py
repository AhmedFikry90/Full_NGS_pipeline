#!/usr/bin/env python3

import sys
import json
import os
from datetime import datetime

def load_json_if_exists(filepath):
    if os.path.exists(filepath):
        with open(filepath, 'r') as f:
            return json.load(f)
    return None

def generate_report(output_dir, sample_name):
    print("\n" + "="*60)
    print("NGS PIPELINE ANALYSIS REPORT")
    print("="*60)
    print(f"Sample: {sample_name}")
    print(f"Date: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print("="*60)

    trim_stats = load_json_if_exists(f"{output_dir}/trimmed/{sample_name}_trimmed_stats.json")
    if trim_stats:
        print("\nREAD STATISTICS:")
        print(f"  Total reads: {trim_stats.get('total_reads', 0):,}")
        print(f"  Total bases: {trim_stats.get('total_bases', 0):,}")
        print(f"  GC content: {trim_stats.get('gc_content', 0):.2f}%")
        print(f"  Average read length: {trim_stats.get('avg_read_length', 0):.1f} bp")
        print(f"  Average quality score: {trim_stats.get('avg_quality', 0):.1f}")

    coverage_stats = load_json_if_exists(f"{output_dir}/qc/aligned/{sample_name}_coverage_summary.json")
    if coverage_stats:
        print("\nCOVERAGE STATISTICS:")
        print(f"  Mean coverage: {coverage_stats.get('mean_coverage', 0):.2f}x")
        print(f"  Median coverage: {coverage_stats.get('median_coverage', 0):.2f}x")
        print(f"  Positions >= 1x: {coverage_stats.get('pct_1x', 0):.2f}%")
        print(f"  Positions >= 10x: {coverage_stats.get('pct_10x', 0):.2f}%")
        print(f"  Positions >= 20x: {coverage_stats.get('pct_20x', 0):.2f}%")
        print(f"  Positions >= 30x: {coverage_stats.get('pct_30x', 0):.2f}%")

    variant_stats = load_json_if_exists(f"{output_dir}/variants/{sample_name}_variant_summary.json")
    if variant_stats:
        print("\nVARIANT STATISTICS:")
        print(f"  Total variants: {variant_stats.get('total_variants', 0):,}")
        print(f"  SNPs: {variant_stats.get('snps', 0):,}")
        print(f"  INDELs: {variant_stats.get('indels', 0):,}")
        print(f"  Ts/Tv ratio: {variant_stats.get('ts_tv_ratio', 0):.3f}")

    annotation_file = f"{output_dir}/annotations/{sample_name}_annotations.json"
    if os.path.exists(annotation_file):
        with open(annotation_file, 'r') as f:
            annot_data = json.load(f)
            print(f"\nANNOTATED VARIANTS: {annot_data.get('total_variants', 0):,}")

    clinical_file = f"{output_dir}/annotations/{sample_name}_clinical_variants.tsv"
    if os.path.exists(clinical_file):
        with open(clinical_file, 'r') as f:
            lines = [line for line in f if line.strip()]
            clinical_count = max(0, len(lines) - 1)
            print(f"CLINICAL VARIANTS: {clinical_count}")

    prioritized_file = f"{output_dir}/annotations/{sample_name}_prioritized_variants.tsv"
    if os.path.exists(prioritized_file):
        with open(prioritized_file, 'r') as f:
            lines = [line for line in f if line.strip()]
            prioritized_count = max(0, len(lines) - 1)
            print(f"PRIORITIZED VARIANTS: {prioritized_count}")

    print("\n" + "="*60)
    print("KEY OUTPUT FILES:")
    print("="*60)
    print(f"  Final BAM: {output_dir}/aligned/{sample_name}_final.bam")
    print(f"  Final VCF: {output_dir}/variants/{sample_name}_final_variants.vcf.gz")
    print(f"  Annotations: {output_dir}/annotations/{sample_name}_annovar.hg38_multianno.txt")
    print(f"  HTML Report: {output_dir}/annotations/{sample_name}_variant_report.html")
    print(f"  MultiQC Report: {output_dir}/qc/aligned/final_multiqc_report.html")
    print("="*60 + "\n")

if __name__ == '__main__':
    if len(sys.argv) != 3:
        print("Usage: generate_report.py <output_dir> <sample_name>")
        sys.exit(1)

    generate_report(sys.argv[1], sys.argv[2])

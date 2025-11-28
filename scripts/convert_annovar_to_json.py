#!/usr/bin/env python3

import sys
import csv
import json

def convert_annovar_to_json(annovar_file, output_file):
    variants = []

    with open(annovar_file, 'r') as f:
        reader = csv.DictReader(f, delimiter='\t')

        for row in reader:
            variant = {
                'chromosome': row.get('Chr', ''),
                'start': row.get('Start', ''),
                'end': row.get('End', ''),
                'ref': row.get('Ref', ''),
                'alt': row.get('Alt', ''),
                'gene': row.get('Gene.refGene', ''),
                'func': row.get('Func.refGene', ''),
                'exonic_func': row.get('ExonicFunc.refGene', ''),
                'aa_change': row.get('AAChange.refGene', ''),
                'dbsnp': row.get('avsnp150', ''),
                'gnomad_af': row.get('gnomad30_genome_AF', '.'),
                'clinsig': row.get('CLINSIG', '.'),
                'clndn': row.get('CLNDN', '.'),
                'cosmic': row.get('cosmic70', '.'),
                'sift_pred': row.get('SIFT_pred', '.'),
                'polyphen_pred': row.get('Polyphen2_HDIV_pred', '.'),
                'cadd_phred': row.get('CADD_phred', '.'),
            }

            variants.append(variant)

    output_data = {
        'total_variants': len(variants),
        'variants': variants
    }

    with open(output_file, 'w') as f:
        json.dump(output_data, f, indent=2)

    print(f"Converted {len(variants)} variants to JSON")
    print(f"Results saved to: {output_file}")

if __name__ == '__main__':
    if len(sys.argv) != 3:
        print("Usage: convert_annovar_to_json.py <annovar_output.txt> <output.json>")
        sys.exit(1)

    convert_annovar_to_json(sys.argv[1], sys.argv[2])

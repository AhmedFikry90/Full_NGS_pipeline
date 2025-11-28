#!/usr/bin/env python3

import sys
import csv

def filter_clinical_variants(annovar_file, output_file):
    clinical_variants = []

    with open(annovar_file, 'r') as f:
        reader = csv.DictReader(f, delimiter='\t')

        for row in reader:
            is_clinical = False
            reasons = []

            if 'ExonicFunc.refGene' in row:
                exonic_func = row.get('ExonicFunc.refGene', '.')
                if exonic_func in ['frameshift deletion', 'frameshift insertion',
                                  'stopgain', 'stoploss', 'nonsynonymous SNV']:
                    is_clinical = True
                    reasons.append(f"Deleterious_mutation:{exonic_func}")

            if 'CLINSIG' in row or 'CLNDN' in row:
                clinsig = row.get('CLINSIG', '.')
                clndn = row.get('CLNDN', '.')

                if clinsig not in ['.', '']:
                    if any(keyword in clinsig.lower() for keyword in
                          ['pathogenic', 'likely_pathogenic', 'drug_response']):
                        is_clinical = True
                        reasons.append(f"ClinVar:{clinsig}")

            if 'gnomad30_genome_AF' in row:
                af = row.get('gnomad30_genome_AF', '.')
                try:
                    if af != '.' and float(af) < 0.01:
                        is_clinical = True
                        reasons.append(f"Rare_variant:AF={af}")
                except ValueError:
                    pass

            cosmic = row.get('cosmic70', '.')
            if cosmic not in ['.', '']:
                is_clinical = True
                reasons.append("COSMIC_variant")

            if is_clinical:
                row['Clinical_reasons'] = ';'.join(reasons)
                clinical_variants.append(row)

    if not clinical_variants:
        print("No clinical variants found")
        with open(output_file, 'w') as f:
            f.write("No clinical variants identified\n")
        return

    with open(output_file, 'w', newline='') as f:
        if clinical_variants:
            fieldnames = list(clinical_variants[0].keys())
            writer = csv.DictWriter(f, fieldnames=fieldnames, delimiter='\t')
            writer.writeheader()
            writer.writerows(clinical_variants)

    print(f"Found {len(clinical_variants)} clinical variants")
    print(f"Results saved to: {output_file}")

if __name__ == '__main__':
    if len(sys.argv) != 3:
        print("Usage: filter_clinical_variants.py <annovar_output.txt> <clinical_variants.tsv>")
        sys.exit(1)

    filter_clinical_variants(sys.argv[1], sys.argv[2])

#!/usr/bin/env python3

import sys
import csv
from datetime import datetime

HTML_TEMPLATE = """
<!DOCTYPE html>
<html>
<head>
    <title>NGS Variant Analysis Report</title>
    <style>
        body {{
            font-family: Arial, sans-serif;
            margin: 20px;
            background-color: #f5f5f5;
        }}
        .container {{
            max-width: 1400px;
            margin: 0 auto;
            background-color: white;
            padding: 30px;
            box-shadow: 0 0 10px rgba(0,0,0,0.1);
        }}
        h1 {{
            color: #2c3e50;
            border-bottom: 3px solid #3498db;
            padding-bottom: 10px;
        }}
        h2 {{
            color: #34495e;
            margin-top: 30px;
        }}
        table {{
            width: 100%;
            border-collapse: collapse;
            margin: 20px 0;
            font-size: 14px;
        }}
        th {{
            background-color: #3498db;
            color: white;
            padding: 12px;
            text-align: left;
        }}
        td {{
            padding: 10px;
            border-bottom: 1px solid #ddd;
        }}
        tr:hover {{
            background-color: #f5f5f5;
        }}
        .pathogenic {{
            background-color: #e74c3c;
            color: white;
            padding: 2px 6px;
            border-radius: 3px;
        }}
        .likely-pathogenic {{
            background-color: #e67e22;
            color: white;
            padding: 2px 6px;
            border-radius: 3px;
        }}
        .uncertain {{
            background-color: #f39c12;
            color: white;
            padding: 2px 6px;
            border-radius: 3px;
        }}
        .benign {{
            background-color: #27ae60;
            color: white;
            padding: 2px 6px;
            border-radius: 3px;
        }}
        .summary {{
            background-color: #ecf0f1;
            padding: 15px;
            border-radius: 5px;
            margin: 20px 0;
        }}
        .summary-item {{
            display: inline-block;
            margin: 10px 20px 10px 0;
        }}
        .summary-label {{
            font-weight: bold;
            color: #2c3e50;
        }}
        .summary-value {{
            color: #3498db;
            font-size: 18px;
        }}
    </style>
</head>
<body>
    <div class="container">
        <h1>NGS Variant Analysis Report</h1>
        <p><strong>Generated:</strong> {date}</p>

        <div class="summary">
            <h2>Summary Statistics</h2>
            <div class="summary-item">
                <span class="summary-label">Total Variants:</span>
                <span class="summary-value">{total_variants}</span>
            </div>
            <div class="summary-item">
                <span class="summary-label">Exonic Variants:</span>
                <span class="summary-value">{exonic_variants}</span>
            </div>
            <div class="summary-item">
                <span class="summary-label">Clinical Variants:</span>
                <span class="summary-value">{clinical_variants}</span>
            </div>
        </div>

        <h2>Top Priority Variants</h2>
        <table>
            <thead>
                <tr>
                    <th>Gene</th>
                    <th>Position</th>
                    <th>Ref/Alt</th>
                    <th>Function</th>
                    <th>AA Change</th>
                    <th>ClinVar</th>
                    <th>gnomAD AF</th>
                    <th>CADD</th>
                </tr>
            </thead>
            <tbody>
                {variant_rows}
            </tbody>
        </table>
    </div>
</body>
</html>
"""

def format_clinsig(clinsig):
    if not clinsig or clinsig == '.':
        return ''

    clinsig_lower = clinsig.lower()
    if 'pathogenic' in clinsig_lower and 'conflicting' not in clinsig_lower:
        if 'likely' in clinsig_lower:
            return f'<span class="likely-pathogenic">{clinsig}</span>'
        return f'<span class="pathogenic">{clinsig}</span>'
    elif 'uncertain' in clinsig_lower:
        return f'<span class="uncertain">{clinsig}</span>'
    elif 'benign' in clinsig_lower:
        return f'<span class="benign">{clinsig}</span>'
    return clinsig

def create_variant_report(annovar_file, output_file):
    variants = []
    exonic_count = 0
    clinical_count = 0

    with open(annovar_file, 'r') as f:
        reader = csv.DictReader(f, delimiter='\t')

        for row in reader:
            variants.append(row)

            if row.get('Func.refGene', '') in ['exonic', 'splicing']:
                exonic_count += 1

            clinsig = row.get('CLINSIG', '.')
            if clinsig != '.' and 'pathogenic' in clinsig.lower():
                clinical_count += 1

    top_variants = variants[:100]

    variant_rows = []
    for var in top_variants:
        position = f"{var.get('Chr', '')}:{var.get('Start', '')}"
        ref_alt = f"{var.get('Ref', '')}/{var.get('Alt', '')}"
        aa_change = var.get('AAChange.refGene', '.')
        if len(aa_change) > 50:
            aa_change = aa_change[:50] + '...'

        row_html = f"""
            <tr>
                <td><strong>{var.get('Gene.refGene', '')}</strong></td>
                <td>{position}</td>
                <td>{ref_alt}</td>
                <td>{var.get('ExonicFunc.refGene', var.get('Func.refGene', ''))}</td>
                <td>{aa_change}</td>
                <td>{format_clinsig(var.get('CLINSIG', '.'))}</td>
                <td>{var.get('gnomad30_genome_AF', '.')}</td>
                <td>{var.get('CADD_phred', '.')}</td>
            </tr>
        """
        variant_rows.append(row_html)

    html_content = HTML_TEMPLATE.format(
        date=datetime.now().strftime('%Y-%m-%d %H:%M:%S'),
        total_variants=len(variants),
        exonic_variants=exonic_count,
        clinical_variants=clinical_count,
        variant_rows=''.join(variant_rows)
    )

    with open(output_file, 'w') as f:
        f.write(html_content)

    print(f"HTML report created with {len(variants)} variants")
    print(f"Report saved to: {output_file}")

if __name__ == '__main__':
    if len(sys.argv) != 3:
        print("Usage: create_variant_report.py <annovar_output.txt> <report.html>")
        sys.exit(1)

    create_variant_report(sys.argv[1], sys.argv[2])

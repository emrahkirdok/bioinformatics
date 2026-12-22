#!/bin/bash

#SBATCH -J alignment

#SBATCH -p barbun
#SBATCH -N 1
#SBATCH -n 1
#SBATCH -c 20
#SBATCH --time=01:00:00

#SBATCH -o logs/%x-%j-%N-%u.out
#SBATCH -e logs/%x-%j-%N-%u.err

# stop if a command fails
set -euo pipefail

# containers
SINGULARITY_BCFTOOLS=containers/bcftools_1.19.sif

# predict the consequence of each candidate variant
singularity exec ${SINGULARITY_BCFTOOLS} bcftools csq -f data/reference/CBF_locus.fa -g data/reference/CBF_locus.gff3 -p a \
    -Oz -o results/vcf/candidates.csq.vcf.gz results/vcf/candidates.vcf.gz

# write the result as a table
singularity exec ${SINGULARITY_BCFTOOLS} bcftools query -f '%POS\t%REF\t%ALT\t%INFO/BCSQ\n' results/vcf/candidates.csq.vcf.gz > results/vcf/candidates.csq.tsv

echo "Done. Candidate variants:"
column -t results/vcf/candidates.csq.tsv

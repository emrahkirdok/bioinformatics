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

# write the header line, then add one line per variant
echo -e "CHROM\tPOS\tREF\tALT\tQUAL\tN1\tN2\tS1\tS2" > results/vcf/genotypes.tsv
singularity exec ${SINGULARITY_BCFTOOLS} bcftools query -f '%CHROM\t%POS\t%REF\t%ALT\t%QUAL[\t%GT]\n' results/vcf/filtered.vcf.gz >> results/vcf/genotypes.tsv

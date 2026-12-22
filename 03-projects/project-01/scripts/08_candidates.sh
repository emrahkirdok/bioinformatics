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

# variants that separate sensitive (S1, S2) from tolerant (N1, N2) accessions
singularity exec ${SINGULARITY_BCFTOOLS} bcftools view -i 'GT[0]="RR" && GT[1]="RR" && GT[2]="AA" && GT[3]="AA"' \
    -Oz -o results/vcf/candidates.vcf.gz results/vcf/filtered.vcf.gz

singularity exec ${SINGULARITY_BCFTOOLS} bcftools index results/vcf/candidates.vcf.gz

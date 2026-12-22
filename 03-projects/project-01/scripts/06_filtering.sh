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

# flag low-quality sites
singularity exec ${SINGULARITY_BCFTOOLS} bcftools filter -e 'QUAL<30 || INFO/DP<20' -s LowQual -Oz -o results/vcf/flagged.vcf.gz results/vcf/raw.vcf.gz

# keep PASS sites, then drop sites with heterozygous calls (A. thaliana is a selfer: hets are suspicious)
singularity exec ${SINGULARITY_BCFTOOLS} bcftools view -f PASS -e 'GT="het"' -Oz -o results/vcf/filtered.vcf.gz results/vcf/flagged.vcf.gz
singularity exec ${SINGULARITY_BCFTOOLS} bcftools index results/vcf/filtered.vcf.gz

# summary statistics
singularity exec ${SINGULARITY_BCFTOOLS} bcftools stats results/vcf/filtered.vcf.gz > results/vcf/filtered.stats.txt

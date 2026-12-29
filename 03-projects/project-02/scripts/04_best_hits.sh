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

# keep the best hit per marker per MAG
# columns: MAG  marker  protein  bitscore
# "|| true" is needed because a MAG without any hit is not an error
for t in results/hmm/*.tbl; do
    m=$(basename $t .tbl)
    grep -v '^#' $t | awk -v m=$m '{print m"\t"$3"\t"$1"\t"$6}' || true
done | sort -k1,1 -k2,2 -k4,4gr | awk '!seen[$1,$2]++' > results/best_hits.tsv

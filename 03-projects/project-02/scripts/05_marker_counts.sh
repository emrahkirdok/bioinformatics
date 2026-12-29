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

# count the markers of each MAG
echo -e "MAG\tn_markers" > results/marker_counts.tsv
for f in results/genomes/*.fna; do
    m=$(basename $f .fna)
    n=$(awk -v m=$m '$1==m' results/best_hits.tsv | wc -l)
    echo -e "$m\t$n" >> results/marker_counts.tsv
done

# a MAG needs at least 8 markers to enter the tree
awk 'NR>1 && $2>=8 {print $1}' results/marker_counts.tsv > results/mags_kept.txt

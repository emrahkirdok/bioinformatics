# Setup the system for Project 1

First let's go to your scratch folder and create project dir:

Check if you have Lectures folder

```bash
cd /arc/scratch/{USER}/Lectures
mkdir Project01
cd Project01
```

Now download the data:

```bash
wget https://github.com/emrahkirdok/bioinformatics/raw/refs/heads/main/03-projects/project-01/data.tar.gz
tar -xzf data.tar.gz
```

## Download the containers

```bash
mkdir -p containers

singularity pull containers/fastp_0.23.4.sif   docker://quay.io/biocontainers/fastp:0.23.4--h125f33a_5
singularity pull containers/bwa_0.7.17.sif     docker://quay.io/biocontainers/bwa:0.7.17--he4a0461_11
singularity pull containers/samtools_1.19.sif  docker://quay.io/biocontainers/samtools:1.19--h50ea8bc_0
singularity pull containers/bcftools_1.19.sif  docker://quay.io/biocontainers/bcftools:1.19--h8b25389_1
singularity pull containers/seqkit_2.3.1.sif   docker://quay.io/biocontainers/seqkit:2.3.1--h9ee0642_0
```

## Check the containers

```bash
singularity exec containers/fastp_0.23.4.sif fastp --version
singularity exec containers/bwa_0.7.17.sif bwa
singularity exec containers/samtools_1.19.sif samtools --version
singularity exec containers/bcftools_1.19.sif bcftools --version
singularity exec containers/seqkit_2.3.1.sif seqkit version
```

`bwa` has no version option. It prints its version in the help text.

## Use the containers

Write `singularity exec`, the container path, and then the command:

```bash
singularity exec containers/bwa_0.7.17.sif bwa index data/reference/CBF_locus.fa
```

In a pipe, do this for each tool:

```bash
singularity exec containers/bcftools_1.19.sif bcftools view -H results/vcf/raw.vcf.gz | wc -l
```

Commands such as `awk`, `sort`, `wc` and `zcat` are already on the system and do not need a container.

The complete solution, `scripts/run_all.sh`, uses these containers.

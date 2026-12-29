# Project 1 

Project Name: Variant calling in a plant: the cold-tolerance locus of *Arabidopsis thaliana*
Time: about 2–3 hours. Compute: a cluster with Slurm and Singularity (every step is short).

## 1. The biological question

*Arabidopsis thaliana* grows from northern Scandinavia to North Africa. Northern accessions
survive freezing; many southern accessions do not. A large part of this difference maps to
a small region on chromosome 4 that carries three tandemly duplicated transcription factor
genes: **CBF1, CBF2 and CBF3** (also called DREB1B, DREB1C, DREB1A). CBF proteins switch on
the cold-acclimation programme, and natural loss-of-function alleles of *CBF2* have been
found in accessions from warm climates.

You are given short-read sequencing data for four accessions:

| Sample | Origin (fictional) | Freezing tolerance |
|--------|--------------------|--------------------|
| N1     | northern           | tolerant           |
| N2     | northern           | tolerant           |
| S1     | southern           | sensitive          |
| S2     | southern           | sensitive          |

**Your task:** find the DNA variants in the CBF region, and decide which variant is the most
likely cause of the freezing sensitivity of S1 and S2.

Background reading:

- Gehan et al. (2015) *Plant Journal* 84:682–693 — natural variation in the CBF pathway and local adaptation.
- Monroe et al. (2016) *Molecular Ecology* 25:3632–3644 — repeated evolution of CBF loss-of-function alleles in warm climates.
- Oakley et al. (2014) *Molecular Ecology* 23:4304–4315 — QTL for freezing tolerance and fitness.

## 2. The data

```
data/
├── reference/
│   ├── CBF_locus.fa      40 kb of the real TAIR10 reference, chromosome 4: 13,000,001–13,040,000
│   └── CBF_locus.gff3    Ensembl Plants gene annotation for the same region
└── reads/
    └── {N1,N2,S1,S2}_R{1,2}.fastq.gz   paired-end Illumina-style reads, 2 x 100 bp
```

Two things to know:

- The reference and the annotation are **real** (TAIR10 / Ensembl Plants release 63).
  Coordinates were shifted so the region starts at 1: `TAIR10 position = position + 13,000,000`.
- The reads are **simulated**. The four accessions and their variants were designed for
  teaching; they are inspired by the published biology but are not real genotypes. The reads
  include realistic problems: base quality that drops towards the 3' end, adapter
  read-through, a few contaminant reads, and reads from a paralogous sequence that is not
  in the reference.

## 3. Setup

The tools run from Singularity containers, and the steps run as Slurm jobs on the cluster.
All commands are run from the project root (the directory that contains this README).

Download the containers with the commands in [CONTAINERS.md](CONTAINERS.md). You do this only once.

Create the output folders:

```bash
mkdir -p logs
mkdir -p scripts
mkdir -p results/qc results/trimmed results/bam results/vcf 
```

The `logs` folder must exist before you submit a job, because Slurm writes its messages there.

### How to run a tool

Every tool is started with `singularity exec`, the container, and then the command:

```bash
singularity exec containers/seqkit_2.3.1.sif seqkit version
```

Commands such as `awk`, `sort` and `grep` are already on the system and do not need a container.

### How to submit a job

Short commands that only look at a file can be typed in the terminal. The analysis steps are submitted as jobs. Each step below names its job file. 

Let's look at the script for the first step:

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-01/scripts/01_trimming.sh -P scripts/
```

Plese don't forget, you need to add `#SBATCH -A egitimg24` to run the jobs using the lecture quota!

Submit it like this:

```bash
sbatch scripts/01_trimming.sh
```

Always chec the status of the jobs:

```bash
squeue -u $USER
```

Always check if you have the log output of the jobs:

```bash
ls logs
```

Each step needs the results of the step before it. Wait until a job is finished before you submit the next one and look at its `.err` file if a result is missing.

## Step 1 — Look at the data before you touch it

```bash
ls -lh data/reads
zcat data/reads/N1_R1.fastq.gz | head -8
```

A FASTQ record has four lines, so the number of reads is the number of lines divided by 4:

```bash
for f in data/reads/*_R1.fastq.gz; do
    echo "$f $(( $(zcat $f | wc -l) / 4 ))"
done
```

`seqkit` does the same and more:

```bash
singularity exec containers/seqkit_2.3.1.sif seqkit stats data/reads/*.fastq.gz
```

Now the reference and the annotation:

```bash
grep '>' data/reference/CBF_locus.fa
grep -v '>' data/reference/CBF_locus.fa | tr -d '\n' | wc -c

grep -v '^#' data/reference/CBF_locus.gff3 | cut -f3 | sort | uniq -c

# a readable gene list: start, end, strand, name
awk -F'\t' -v OFS='\t' '$3=="gene" {match($9, /Name=[^;]+/); print $4, $5, $7, substr($9, RSTART+5, RLENGTH-5)}' \
    data/reference/CBF_locus.gff3
```

**Questions**
1. How many read pairs does each sample have? With 2 x 100 bp reads and a 40 kb reference, what coverage do you expect?
2. How many protein-coding genes are in the region? On which strand are the three CBF genes?
3. Note that *CBF3* appears under its other name. Which one?

## Step 2 — Quality control and trimming

Job file: `scripts/01_trimming.sh` Download it like this and run using sbatch command:

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-01/scripts/01_trimming.sh -P scripts/
```

What does it do?

```bash
singularity exec containers/fastp_0.23.4.sif fastp \
    -i data/reads/N1_R1.fastq.gz -I data/reads/N1_R2.fastq.gz \
    -o results/trimmed/N1_R1.trim.fastq.gz -O results/trimmed/N1_R2.trim.fastq.gz \
    --detect_adapter_for_pe --cut_tail --cut_mean_quality 20 --length_required 50 \
    --html results/qc/N1.fastp.html --json results/qc/N1.fastp.json \
    2> results/qc/N1.fastp.log
```

Read `results/qc/N1.fastp.log` and open the HTML report in a browser
(copy it to your own computer first).

Typing this four times is error-prone. Use a loop:

```bash
for s in N1 N2 S1 S2; do
    singularity exec containers/fastp_0.23.4.sif fastp \
        -i data/reads/${s}_R1.fastq.gz -I data/reads/${s}_R2.fastq.gz \
        -o results/trimmed/${s}_R1.trim.fastq.gz -O results/trimmed/${s}_R2.trim.fastq.gz \
        --detect_adapter_for_pe --cut_tail --cut_mean_quality 20 --length_required 50 \
        --html results/qc/${s}.fastp.html --json results/qc/${s}.fastp.json \
        2> results/qc/${s}.fastp.log
done

grep -H -E 'adapter trimmed|too short' results/qc/*.log
```

**Questions**
4. Where in the read is base quality lowest? Why is that typical for Illumina data?
5. How many reads had adapters? Why does adapter sequence appear at the 3' end of a read at all?

## Step 3 — Index the reference and map the reads

Download the scripts like this:

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-01/scripts/02_index_reference.sh -P scripts/
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-01/scripts/03_mapping.sh -P scripts/
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-01/scripts/04_mapping_summary.sh -P scripts/
```

Job files: `scripts/02_index_reference.sh`, `scripts/03_mapping.sh`, `scripts/04_mapping_summary.sh`

```bash
singularity exec containers/bwa_0.7.17.sif bwa index data/reference/CBF_locus.fa
singularity exec containers/samtools_1.19.sif samtools faidx data/reference/CBF_locus.fa
```

Map, convert to BAM and sort in one pipe. No intermediate SAM file is written to disk.
The `-R` option adds a read group; the `SM` tag is how the variant caller will know which
reads belong to which sample.

```bash
for s in N1 N2 S1 S2; do
    singularity exec containers/bwa_0.7.17.sif bwa mem -R "@RG\tID:${s}\tSM:${s}\tPL:ILLUMINA" data/reference/CBF_locus.fa \
        results/trimmed/${s}_R1.trim.fastq.gz results/trimmed/${s}_R2.trim.fastq.gz \
        2> results/bam/${s}.bwa.log \
      | singularity exec containers/samtools_1.19.sif samtools sort -o results/bam/${s}.sorted.bam -
    singularity exec containers/samtools_1.19.sif samtools index results/bam/${s}.sorted.bam
done
```

Inspect the result:

```bash
singularity exec containers/samtools_1.19.sif samtools view -H results/bam/N1.sorted.bam          # header
singularity exec containers/samtools_1.19.sif samtools view results/bam/N1.sorted.bam | head -3   # first alignments
singularity exec containers/samtools_1.19.sif samtools flagstat results/bam/N1.sorted.bam
singularity exec containers/samtools_1.19.sif samtools coverage results/bam/N1.sorted.bam
```

A compact summary for all samples:

```bash
for s in N1 N2 S1 S2; do
    singularity exec containers/samtools_1.19.sif samtools coverage results/bam/${s}.sorted.bam \
      | awk -v s=$s 'NR==2 {print s, "reads="$4, "breadth="$6"%", "meandepth="$7, "meanMAPQ="$9}'
done | column -t
```

**Questions**
6. What percentage of reads mapped? What could the unmapped reads be? (Hint: extract a few with `samtools view -f 4` and think about how you would identify them.)
7. Is the mean depth what you predicted in Question 1? If not, where did the bases go?

## Step 4 — Call variants

Download the script like this:

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-01/scripts/05_variant_calling.sh -P scripts/
```


Job file: `scripts/05_variant_calling.sh`

`bcftools mpileup` summarises the evidence at every position; `bcftools call` decides where
the samples differ from the reference. Giving all four BAM files at once produces one
multi-sample VCF.

```bash
singularity exec containers/bcftools_1.19.sif bcftools mpileup -f data/reference/CBF_locus.fa -a AD,DP -q 20 -Q 20 \
    results/bam/*.sorted.bam -Ou \
  | singularity exec containers/bcftools_1.19.sif bcftools call -mv -Oz -o results/vcf/raw.vcf.gz
singularity exec containers/bcftools_1.19.sif bcftools index results/vcf/raw.vcf.gz
```

Look at the VCF:

```bash
singularity exec containers/bcftools_1.19.sif bcftools view -h results/vcf/raw.vcf.gz | tail -5    # end of the header, with the sample names
singularity exec containers/bcftools_1.19.sif bcftools view -H results/vcf/raw.vcf.gz | head -5    # first records
singularity exec containers/bcftools_1.19.sif bcftools view -H results/vcf/raw.vcf.gz | wc -l
singularity exec containers/bcftools_1.19.sif bcftools view -H -v snps   results/vcf/raw.vcf.gz | wc -l
singularity exec containers/bcftools_1.19.sif bcftools view -H -v indels results/vcf/raw.vcf.gz | wc -l
```

**Questions**
8. What do `-q 20` and `-Q 20` do? What do `-m` and `-v` do in `bcftools call`?
9. How many raw variants are there? How many SNPs and how many indels?

## Step 5 — Filter

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-01/scripts/06_filtering.sh -P scripts/
```

Job file: `scripts/06_filtering.sh`

Not every call is real. Start by looking at the distribution of the quality values:

```bash
singularity exec containers/bcftools_1.19.sif bcftools query -f '%POS\t%QUAL\t%INFO/DP[\t%GT:%AD]\n' results/vcf/raw.vcf.gz | sort -k2,2g | head -20
```

Look at the genotypes of the low-quality calls. *A. thaliana* is a selfing species, so
natural accessions are almost completely homozygous. A heterozygous call (`0/1`) with a
low alternative-allele count is far more likely to be an artefact than a real variant.

```bash
# 1) flag low-quality sites
singularity exec containers/bcftools_1.19.sif bcftools filter -e 'QUAL<30 || INFO/DP<20' -s LowQual -Oz -o results/vcf/flagged.vcf.gz results/vcf/raw.vcf.gz

# 2) keep PASS sites and drop sites where any sample is heterozygous
singularity exec containers/bcftools_1.19.sif bcftools view -f PASS -e 'GT="het"' -Oz -o results/vcf/filtered.vcf.gz results/vcf/flagged.vcf.gz
singularity exec containers/bcftools_1.19.sif bcftools index results/vcf/filtered.vcf.gz

singularity exec containers/bcftools_1.19.sif bcftools stats results/vcf/filtered.vcf.gz | grep '^SN'
```

**Questions**
10. How many variants were removed by each of the two filters?
11. The removed heterozygous calls cluster in three places. Print them and find the three clusters. What kind of sequence could produce clusters of low-frequency mismatches? (Remember that CBF1, CBF2 and CBF3 are themselves duplicates of each other.)
12. One of the removed heterozygous sites looks different from the others. Find it with
    `singularity exec containers/bcftools_1.19.sif bcftools query -f '%POS\t%QUAL[\t%GT:%AD]\n' -i 'GT="het"' results/vcf/flagged.vcf.gz`
    and look at the allele depths. Was it right to remove it? What does this tell you about hard filters?

## Step 6 — From a VCF to a table

Download like this:

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-01/scripts/07_genotype_table.sh -P scripts/
```

Job file: `sbatch/07_genotype_table.sh`

```bash
( echo -e "CHROM\tPOS\tREF\tALT\tQUAL\tN1\tN2\tS1\tS2"
  singularity exec containers/bcftools_1.19.sif bcftools query -f '%CHROM\t%POS\t%REF\t%ALT\t%QUAL[\t%GT]\n' results/vcf/filtered.vcf.gz
) > results/vcf/genotypes.tsv

column -t results/vcf/genotypes.tsv | less -S
```

How are the variants shared between accessions?

```bash
singularity exec containers/bcftools_1.19.sif bcftools query -f '[%GT ]\n' results/vcf/filtered.vcf.gz | sort | uniq -c | sort -k1,1nr
```

**Question**
13. How many variants are private to one accession? How many are shared by all four? What does a variant shared by all four samples tell you about the reference accession (Col-0)?

## Step 7 — Find the variants that follow the phenotype

Download like this:

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-01/scripts/08_candidates.sh -P scripts/
```

Job file: `sbatch/08_candidates.sh`

A causal variant for freezing sensitivity must be present in both sensitive accessions and
absent from both tolerant ones. Samples are numbered from 0 in the order of the VCF header
(N1=0, N2=1, S1=2, S2=3).

```bash
singularity exec containers/bcftools_1.19.sif bcftools view -i 'GT[0]="RR" && GT[1]="RR" && GT[2]="AA" && GT[3]="AA"' \
    -Oz -o results/vcf/candidates.vcf.gz results/vcf/filtered.vcf.gz
singularity exec containers/bcftools_1.19.sif bcftools index results/vcf/candidates.vcf.gz

singularity exec containers/bcftools_1.19.sif bcftools view -H results/vcf/candidates.vcf.gz | cut -f1,2,4,5,6
```

The same can be done with `awk` on the table from Step 6:

```bash
awk -F'\t' 'NR==1 || ($6=="0/0" && $7=="0/0" && $8=="1/1" && $9=="1/1")' results/vcf/genotypes.tsv
```

## Step 8 — Predict the consequence of each candidate

Download like this:

```bash
wget https://raw.githubusercontent.com/emrahkirdok/bioinformatics/refs/heads/main/03-projects/project-01/scripts/09_consequences.sh -P scripts/
```

Job file: `sbatch/09_consequences.sh`

```bash
singularity exec containers/bcftools_1.19.sif bcftools csq -f data/reference/CBF_locus.fa -g data/reference/CBF_locus.gff3 -p a \
    -Oz -o results/vcf/candidates.csq.vcf.gz results/vcf/candidates.vcf.gz

singularity exec containers/bcftools_1.19.sif bcftools query -f '%POS\t%REF\t%ALT\t%INFO/BCSQ\n' results/vcf/candidates.csq.vcf.gz \
    | tr ',' '\n' | cut -c1-100
```

The `BCSQ` field reads `consequence|gene|transcript|biotype|strand|amino-acid change|DNA change`.
A `.` means the variant is not inside any annotated transcript.

**Questions**
14. Make a table of the candidates: position, gene, consequence. Which one would you test first in the lab, and why?
15. What is the TAIR10 chromosome 4 coordinate of that variant?
16. Describe what happens to the protein. How long is the normal protein, and where does the mutant one end?
17. One candidate lies about 200 bp upstream of *CBF3/DREB1A*. Can you exclude it as the causal variant with these data? What experiment or additional data would help?
18. Four accessions are a very small sample. Why can't this analysis prove causality, and how many of the candidates would you expect to remain if you sequenced 100 accessions?

## Step 9 — Always look at the reads

Never trust a variant you have not seen. Open the candidate in the text alignment viewer
(`q` to quit, `?` for help):

```bash
singularity exec containers/samtools_1.19.sif samtools tview -p CBF_locus:15900 results/bam/S1.sorted.bam data/reference/CBF_locus.fa
singularity exec containers/samtools_1.19.sif samtools tview -p CBF_locus:15900 results/bam/N1.sorted.bam data/reference/CBF_locus.fa
```

Or without the interactive viewer:

```bash
singularity exec containers/samtools_1.19.sif samtools tview -d T -p CBF_locus:15900 results/bam/S1.sorted.bam data/reference/CBF_locus.fa | head -15
```

## Challenges

- **A.** Write the whole analysis as one script, `my_pipeline.sh`, that takes the sample names from a text file. Compare it with `scripts/run_all.sh`.
- **B.** Run `bcftools csq` on all filtered variants and count the consequence types with `cut`, `sort` and `uniq -c`. Which genes carry missense variants?
- **C.** Use `bcftools consensus` to build the *CBF2* sequence of S1, and translate it with `seqkit translate` (the gene is on the minus strand).
- **D.** Subsample N1 to 25 % of its reads with `seqkit sample -p 0.25 -s 11` (use the same seed for R1 and R2) and repeat the calling for that sample. Which variants are lost first?
- **E.** Repeat Step 5 with `QUAL<100`. How many true variants do you lose? `answers/planted_variants.tsv` lists the variants that were put into the data.

## Files for the instructor

`answers/` contains the planted variants, the expected genotype table, the expected
candidate list, and the script that simulated the reads. `scripts/run_all.sh` is the complete
solution, and `sbatch/` has the same solution as one job file per step. Remove all three
before giving the project to students if you want them to work blind.

Expected numbers (bwa 0.7.17, samtools/bcftools 1.19, fastp 0.23.4; other versions may differ by a call or two):
93 raw variants → 82 after the quality filter → 75 after removing heterozygous sites
(66 SNPs, 9 indels); 76 variants were planted; 7 candidates follow the phenotype.

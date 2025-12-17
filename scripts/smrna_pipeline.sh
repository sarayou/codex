#!/usr/bin/env bash
# smrna_pipeline.sh
# End-to-end example workflow for 24 nt (and other size classes) small RNA analysis in Arabidopsis TAIR10.
# Requirements: cutadapt, ShortStack (>=3.8.5), samtools, bedtools, HOMER, R with DESeq2, GNU parallel (optional).
# Raw data: single-end FASTQ files named NC_1.fastq, NC_2.fastq, NC_3.fastq, met1_1.fastq, met1_2.fastq, ddcc_1.fastq, ddcc_2.fastq
# Genome: TAIR10 reference FASTA, with accompanying ShortStack index built by bowtie/bowtie2.

set -euo pipefail

# --------------------------
# User configuration
# --------------------------
RAW_DIR="data/raw"                  # directory containing *.fastq
WORKDIR="analysis"                  # base output directory
ADAPTER="AGATCGGAAGAGCACACGTCTGAACTCCAGTCAC"   # 3' adapter to trim (update as needed)
GENOME_FA="/path/to/TAIR10.fa"      # TAIR10 FASTA
SHORTSTACK_GENOME_INDEX="/path/to/TAIR10" # prefix to Bowtie/Bowtie2 index ShortStack will use
THREADS="8"

# size classes to quantify
SIZE_CLASSES=(21 22 23 24)

# sample groups
controls=(NC_1 NC_2 NC_3)
met1=(met1_1 met1_2)
ddcc=(ddcc_1 ddcc_2)
all_samples=("${controls[@]}" "${met1[@]}" "${ddcc[@]}")

# --------------------------
# Helper functions
# --------------------------
log() { echo "[$(date +%F' '%T)] $*" >&2; }

trim_reads() {
  mkdir -p "${WORKDIR}/trimmed" "${WORKDIR}/logs"
  for sample in "${all_samples[@]}"; do
    log "Trimming adapters for ${sample}"
    cutadapt \
      -a "$ADAPTER" \
      -m 18 -M 30 \
      -o "${WORKDIR}/trimmed/${sample}_trimmed.fastq" \
      "${RAW_DIR}/${sample}.fastq" \
      > "${WORKDIR}/logs/cutadapt_${sample}.log"
  done
}

run_shortstack_align() {
  mkdir -p "${WORKDIR}/shortstack"
  for sample in "${all_samples[@]}"; do
    log "Aligning ${sample} with ShortStack"
    ShortStack \
      --readfile "${WORKDIR}/trimmed/${sample}_trimmed.fastq" \
      --genomefile "$GENOME_FA" \
      --bowtieindex "$SHORTSTACK_GENOME_INDEX" \
      --outdir "${WORKDIR}/shortstack/${sample}" \
      --bamfile \
      --align_only \
      --dicermin 21 --dicermax 24 \
      --mincov 1 \
      --mismatch 1 \
      --threads "$THREADS"
  done
}

extract_size_bams() {
  for sample in "${all_samples[@]}"; do
    bam="${WORKDIR}/shortstack/${sample}/Alignments.bam"
    for sz in "${SIZE_CLASSES[@]}"; do
      log "Extracting ${sz}nt alignments for ${sample}"
      samtools view -h "$bam" \
        | awk -v sz="$sz" 'BEGIN{OFS="\t"} /^@/ {print; next} { if (length($10)==sz) print }' \
        | samtools view -b -o "${WORKDIR}/shortstack/${sample}/${sample}.${sz}nt.bam" -
      samtools index "${WORKDIR}/shortstack/${sample}/${sample}.${sz}nt.bam"
    done
  done
}

cluster_by_size() {
  for sample in "${all_samples[@]}"; do
    for sz in "${SIZE_CLASSES[@]}"; do
      log "Clustering ${sz}nt reads for ${sample}"
      ShortStack \
        --bamfile "${WORKDIR}/shortstack/${sample}/${sample}.${sz}nt.bam" \
        --genomefile "$GENOME_FA" \
        --outdir "${WORKDIR}/shortstack/${sample}/clusters_${sz}nt" \
        --dicermin "$sz" --dicermax "$sz" \
        --mincov 1 \
        --pad 50 \
        --threadsen "$THREADS"
    done
  done
}

make_core_bed() {
  mkdir -p "${WORKDIR}/core"
  # Convert control clusters (24nt) to BED and merge
  bed_files=()
  for sample in "${controls[@]}"; do
    clusters_txt="${WORKDIR}/shortstack/${sample}/clusters_24nt/Clusters.txt"
    bed_file="${WORKDIR}/core/${sample}_clusters.bed"
    log "Converting clusters for ${sample} to BED"
    awk 'NR>1 {print $2"\t"$3-1"\t"$4"\t"$1";"$10";"$11"\t"$9"\t"$5}' "$clusters_txt" > "$bed_file"
    bed_files+=("$bed_file")
  done

  log "Merging control clusters into core.bed"
  mergePeaks "${bed_files[@]}" -d 50 > "${WORKDIR}/core/core.bed"
}

make_tag_directories() {
  mkdir -p "${WORKDIR}/tags"
  for sample in "${all_samples[@]}"; do
    log "Building HOMER TagDirectory for ${sample}"
    makeTagDirectory "${WORKDIR}/tags/${sample}" "${WORKDIR}/shortstack/${sample}/Alignments.bam" -format sam -single
    # Split by size for convenience
    for sz in "${SIZE_CLASSES[@]}"; do
      makeTagDirectory "${WORKDIR}/tags/${sample}_${sz}nt" "${WORKDIR}/shortstack/${sample}/${sample}.${sz}nt.bam" -format sam -single
    done
  done
}

annotate_core_counts() {
  mkdir -p "${WORKDIR}/counts"
  log "Annotating core peaks across all samples"
  annotatePeaks.pl "${WORKDIR}/core/core.bed" none -size given -noadj \
    -d "${WORKDIR}/tags"/* \
    > "${WORKDIR}/counts/core_counts.txt"
}

run_all() {
  trim_reads
  run_shortstack_align
  extract_size_bams
  cluster_by_size
  make_core_bed
  make_tag_directories
  annotate_core_counts
  log "Pipeline finished. Proceed to DESeq2 with scripts/deseq2_analysis.R"
}

# Uncomment to run the entire workflow when executing the script directly
# run_all


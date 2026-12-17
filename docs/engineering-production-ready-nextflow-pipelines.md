# Engineering Production-Ready Nextflow Pipelines

This course covers the essential skills for engineering production-ready pipelines using current Nextflow and nf-core practices. It focuses on heterogeneous inputs, metadata-aware channel branching, automated tests, continuous integration, documentation, and execution-metric-driven resource tuning. Experience developing Nextflow pipelines is helpful.

**Topics covered:**

- Pipeline portability, scalability, reproducibility, and auditability
- HPC and stable runtime best practices
- Strict syntax, containerization, version control, and documentation
- nf-test and continuous integration (CI) linting and testing
- Metadata-aware dataflow and channel branching
- Navigating the execution report and resource tuning
- Pipeline execution and work directory cleanup on HPC

Review [*Running Nextflow Pipelines on HPC*](running-nextflow-pipelines-on-hpc.md) for introductory HPC execution, troubleshooting, and cleanup practices. Use [*Navigating Strict Syntax in Nextflow 26*](navigating-strict-syntax-nextflow-26.md) and the [*Nextflow HPC Config File Usage Guide*](nextflow-config-usage-guide.md) as syntax and HPC configuration references.

## Production-Ready Pipeline Qualities

Research analyses and production pipelines have different priorities. A research analysis may run only a few times and support exploration; a production pipeline runs at scale and requires reproducibility and auditability.

![Spectrum from repeatable to replicable research](images/nextflow/reproducible_spectrum.png)

Production-ready pipelines have these qualities:

| Name | Definition | Example |
| --- | --- | --- |
| **Repeatable** | Produces identical results when the same person runs the analysis again under the same conditions. | A bioinformatician reruns a Nextflow pipeline with the same input files, parameters, and software versions and receives the same output files. |
| **Reproducible** | Produces identical results when a different person runs the analysis with the same data and defined conditions. | A colleague checks out the pipeline, uses the documented command and profile, and reproduces the original results from the same samplesheet. |
| **Replicable** | Also commonly referred to as **generalizable**. Applies successfully to independent datasets and produces consistent, valid findings. | A pipeline developed with one sequencing batch also processes a new batch that follows the same input requirements and produces valid results. |
| **Robust** | Continues to work under expected changes in data or computing conditions, or fails clearly when it cannot continue safely. | A Nextflow process retries after a temporary scheduler failure, while a malformed samplesheet stops the workflow with a clear validation error. |
| **Auditable** | Also referred to as **traceable**. Records enough information to connect every pipeline run, sample, result, and execution environment. | A completed run includes a Nextflow report, trace file, parameter record, and software-version file so an analyst can determine how each result was produced. |
| **Scalable** | Handles the required analysis throughput while using available computational resources appropriately. | The same workflow processes four samples on a workstation or hundreds of samples on a cluster by allowing independent tasks to run in parallel. |
| **Portable** | Runs consistently across different execution environments and computing systems. | A containerized process uses one Nextflow profile on a laptop and another on a high-performance computing (HPC) cluster without changing its analysis commands. |
| **Modular** | Organizes the code into isolated, reusable analysis components. | fastp is defined as a separate Nextflow module that can be tested independently and reused in another read-processing workflow. |
| **Documented** | Explains pipeline usage, methodology, dependencies, validation, and code clearly enough for others to use and maintain the workflow. | The pipeline documentation provides a valid samplesheet, a runnable command, parameter descriptions, expected outputs, and troubleshooting guidance. |
| **Version Controlled** | Tracks changes to the pipeline code so specific revisions can be reviewed, identified, and recovered. | A production run records the Git tag or commit used, allowing the team to inspect the exact pipeline revision that generated its results. |

![Relationship among repeatability, reproducibility, and replicability](images/nextflow/reproducibility.png){ width="60%" }

## Workshop Data Flow

The target data flow accepts either local FASTQ files or public SRA accessions. Both paths are normalized before mapping, and mapping coverage determines which samples pass:

```text
samplesheet
    ├── local FASTQ ───────────────────────────────┐
    └── SRR ── PREFETCH ── FASTERQDUMP ──────────┤
                                                  └── FASTP ── MAPPING
                                                                  │
                                                        SAMTOOLS_COVERAGE
                                                                  │
                                                     ┌── pass ─────── continue
                                                     └── fail
                                                          │
                                    pass + fail ──────────┴── mapping_qc_summary.tsv
```

## 1: Fork, Clone, and Branch

### Fork the Pipeline

The starting point is the completed `readmap` pipeline from [*Writing Bioinformatics Workflows in Nextflow*](writing-bioinformatics-workflows-in-nextflow.md), stored on the `readmap` branch of the [training repository](https://github.com/Ethan-Hetrick/nextflow_training_full_course/tree/readmap).

1. Open the [training repository](https://github.com/Ethan-Hetrick/nextflow_training_full_course) on GitHub and click **Fork**.

2. On the **Create a new fork** form, select your account under **Owner**. **Uncheck "Copy the `main` branch only"** so the fork includes the `readmap` branch, then click **Create fork**.

3. In the fork, click **Code**, select the **SSH** tab, and copy the clone URL.

4. Clone the `readmap` branch of the fork and enter the project:

    ```bash
    # Clone the fork's readmap branch using the URL copied in the previous step
    git clone -b readmap <CLONE_WITH_SSH_URL> myorg-readmap
    cd myorg-readmap
    ```

### Check the Toolchain

```bash
# Activate pinned nf-core tools (or: module load nextflow/26.04.4 nf-core/4.0.2)
source ~/venvs/nf-core/bin/activate
export NXF_VER='26.04.4'

nf-core --version
nf-test version
nextflow -version
java -version
```

Required versions are nf-core 4.0.2, nf-test 0.9.5, Nextflow 26.04.4, and Java 17.0.18. This training was created and tested with Nextflow v26.04.4. Install Nextflow and nf-core tools by following the [Nextflow installation guide](https://docs.seqera.io/nextflow/install) and the [nf-core tools installation guide](https://nf-co.re/docs/get_started/environment_setup/nf-core-tools), as described in [*Running Nextflow Pipelines on HPC*](running-nextflow-pipelines-on-hpc.md#2-stage-directories-and-install-software).

!!! note "Install nf-test"
    If `nf-test version` fails, install nf-test 0.9.5 by following the
    [nf-test installation guide](https://www.nf-test.com/installation/). The
    install script creates an `nf-test` executable in the current directory;
    move it to a directory on your `$PATH` (e.g. `~/bin`) so the commands in this
    workshop work from any directory:

    ```bash
    curl -fsSL https://get.nf-test.com | bash -s 0.9.5
    mkdir -p ~/bin && mv nf-test ~/bin/
    ```

The test profile uses public test data from
[nf-core/test-datasets](https://github.com/nf-core/test-datasets/tree/viralrecon);
Nextflow stages the remote files automatically, so no test data is stored in the
repository. In `conf/test.config`, confirm the input and reference entries are:

```groovy
input     = "${projectDir}/assets/samplesheet_test.csv"
reference = 'https://raw.githubusercontent.com/nf-core/test-datasets/viralrecon/genome/MN908947.3/primer_schemes/artic/nCoV-2019/V1200/nCoV-2019.reference.fasta'
```

`assets/samplesheet_test.csv` lists raw GitHub URLs for four paired-end
SARS-CoV-2 samples (SRR11140744, SRR11140746, SRR11140748, and SRR11140750).

The `hpc` profile loads `conf/hpc.config`. If the starting repository's copy is not
for your cluster, replace it with your institutional config from
[nf-core/configs](https://github.com/nf-core/configs) as described in the
[*Nextflow HPC Config File Usage Guide*](nextflow-config-usage-guide.md).

Run the starting test and lint checks:

```bash
# Run the test profile
nextflow run . \
    -profile test,hpc,singularity \
    --outdir testing/test_1
```

```bash
# Save release lint results
nf-core pipelines lint --release --markdown nf-core-pipelines-lint.md
```

!!! warning "Local Cache Prompt"
    Type `y` and press `Enter` if nf-core asks whether to delete its local cache.

```bash
# Display release lint results
nf-core pipelines lint --release
```

Create a feature branch:

```bash
git switch -c feature/sra-mapping-qc
```

!!! tip "Check Each Change"
    After each section, run `git status --short` and `git diff --check`. Do not add `work/`, `.nextflow/`, `.nf-test/`, `.nf-test.log`, downloaded SRA data, or results to Git.

## 2: Add SRA Input

### Add SRA to the Samplesheet Schema

Add `sra_accession` as the fourth samplesheet column:

```csv title="samplesheet.csv"
sample,fastq_1,fastq_2,sra_accession
local_single,/absolute/path/local_single.fastq.gz,,
local_paired,/absolute/path/local_paired_R1.fastq.gz,/absolute/path/local_paired_R2.fastq.gz,
sra_sample,,,SRR000001
```

Each row must provide either `fastq_1` with an optional `fastq_2`, or one accession matching `SRR` followed by digits. `SRR000001` only demonstrates the required format; use the instructor-provided accession for a live run.

In `assets/schema_input.json`, add the property:

```json
"sra_accession": {
    "type": "string",
    "pattern": "^$|^SRR\\d+$",
    "errorMessage": "SRA accession must be empty or match SRR followed by digits"
}
```

Within the schema's `items` object, require exactly one input type:

```json
"required": ["sample"],
"oneOf": [
    {
        "title": "Local FASTQ input",
        "required": ["fastq_1"],
        "properties": {
            "fastq_1": { "minLength": 1 },
            "sra_accession": { "maxLength": 0 }
        }
    },
    {
        "title": "Public SRA input",
        "required": ["sra_accession"],
        "properties": {
            "fastq_1": { "maxLength": 0 },
            "fastq_2": { "maxLength": 0 },
            "sra_accession": { "pattern": "^SRR\\d+$" }
        }
    }
]
```

Check the JSON syntax:

```bash
python -m json.tool assets/schema_input.json >/dev/null
```

### Configure the Mixed-Input Test Profile

Keep the existing `test` profile as a test of FASTQ inputs only. Replace the
existing placeholder `test_full` configuration with a copy of the FASTQ-only
profile, and create its samplesheet:

```bash
# Copy the existing FASTQ-only profile and samplesheet
cp conf/test.config conf/test_full.config
cp assets/samplesheet_test.csv assets/samplesheet_test_full.csv
```

In `assets/samplesheet_test_full.csv`, add `sra_accession` as the fourth
column in the header and add an empty fourth field to each existing FASTQ row.
Append the two SRA-only rows:

```bash
echo 'sra_SRR11140744,,,SRR11140744' >> assets/samplesheet_test_full.csv
echo 'sra_SRR11140746,,,SRR11140746' >> assets/samplesheet_test_full.csv
```

`SRR11140744` and `SRR11140746` are real accessions whose FASTQ files are
also listed in the test samplesheet. The `sra_` prefixes keep the SRA sample
identifiers distinct from the corresponding local-input sample identifiers.

In `conf/test_full.config`, replace the samplesheet entry:

```groovy
input = "${projectDir}/assets/samplesheet_test_full.csv"
```

Verify that the existing profile registration is present inside the `profiles`
block in `nextflow.config`:

```groovy
test_full {
    includeConfig 'conf/test_full.config'
}
```

After implementing the SRA input path and installing the SRA modules in the
following sections, run the mixed local/SRA integration test:

```bash
nextflow run . \
    -profile test_full,hpc,singularity \
    --outdir testing/test_full
```

### Install and Configure the SRA Modules

Install the reviewed module versions:

```bash
sha='6d46786420b4d7bc88eba026eb389c0c5535d120'

nf-core modules install sratools/prefetch --sha "$sha"
nf-core modules install sratools/fasterqdump --sha "$sha"
```

!!! note "Pinned Module Revision"
    The SHA keeps the training examples reproducible. Development projects may intentionally select a newer reviewed module revision.

The commands add the module files and record their source revision in `modules.json`. Do not edit files under `modules/nf-core/sratools/`.

Import the modules in `workflows/readmap.nf`:

```groovy
include { SRATOOLS_PREFETCH    } from '../modules/nf-core/sratools/prefetch/main'
include { SRATOOLS_FASTERQDUMP } from '../modules/nf-core/sratools/fasterqdump/main'
```

Create `conf/modules/sratools.config`:

```groovy
process {
    withName: 'SRATOOLS_FASTERQDUMP' {
        ext.args = '--split-files --skip-technical'
    }
}
```

Include it from `conf/modules.config`:

```groovy
includeConfig 'modules/sratools.config'
```

## 3: Route and Normalize Inputs

Update the samplesheet conversion in `subworkflows/local/utils_nfcore_readmap_pipeline/main.nf`. Add `meta.input_type` and emit `[meta, input]` for either source:

```groovy
channel
    .fromList(samplesheetToList(input, "${projectDir}/assets/schema_input.json"))
    .map { meta, fastq_1, fastq_2, sra_accession ->
        def has_fastq = fastq_1 as Boolean
        def has_sra = sra_accession as Boolean

        if (has_fastq == has_sra) {
            error("Sample '${meta.id}' must provide exactly one FASTQ or SRA input")
        }

        if (has_fastq) {
            def reads = fastq_2 ? [fastq_1, fastq_2] : [fastq_1]
            return [
                meta + [input_type: 'FASTQ', single_end: !fastq_2],
                reads
            ]
        }

        return [
            meta + [input_type: 'SRA'],
            sra_accession
        ]
    }
    .set { ch_samplesheet }
```

In `workflows/readmap.nf`, split the channel by source:

```groovy
ch_input_by_source = ch_samplesheet.branch { meta, input ->
    fastq: meta.input_type == 'FASTQ'
    sra:   meta.input_type == 'SRA'
}
```

Run the SRA modules. The temporary `single_end: false` value makes the module exclude an unmatched third FASTQ; the actual value is set after conversion:

```groovy
ch_sra_download = ch_input_by_source.sra.map { meta, accession ->
    [meta + [single_end: false], accession]
}

SRATOOLS_PREFETCH(ch_sra_download, [], [])
SRATOOLS_FASTERQDUMP(SRATOOLS_PREFETCH.out.sra, [], [])
```

Normalize converted SRA reads to the same `[meta, reads]` structure used for local files:

```groovy
ch_sra_reads = SRATOOLS_FASTERQDUMP.out.reads.map { meta, reads ->
    def ordered_reads = (reads instanceof List ? reads : [reads])
        .sort { read -> read.getFileName().toString() }

    if (!(ordered_reads.size() in [1, 2])) {
        error(
            "SRA input for '${meta.id}' produced " +
            "${ordered_reads.size()} FASTQ files; expected one or two"
        )
    }

    [
        meta + [single_end: ordered_reads.size() == 1],
        ordered_reads
    ]
}

ch_reads = ch_input_by_source.fastq.mix(ch_sra_reads)
```

Use the normalized channel for both sides of the existing `skip_qc` condition:

```groovy
if (!params.skip_qc) {
    def adapters = params.adapters
        ? file(params.adapters, checkIfExists: true)
        : []

    PREPROCESSING(ch_reads, adapters)
    ch_reads_for_mapping = PREPROCESSING.out.reads
    ch_multiqc_files = ch_multiqc_files.mix(PREPROCESSING.out.multiqc)
} else {
    ch_reads_for_mapping = ch_reads
}

MAPPING(
    ch_reads_for_mapping,
    file(params.reference, checkIfExists: true)
)
```

When the samplesheet has no SRA rows, the SRA processes receive an empty channel and do not run.

!!! warning "SRA Storage"
    `prefetch` and `fasterq-dump` require network access and temporary storage. Test with a small public accession before increasing concurrency.

## 4: Branch on Mapping QC

### Emit Coverage

In `subworkflows/local/mapping/main.nf`, emit the SAMtools coverage file:

```groovy
emit:
bam      = MINIBWA_MAP.out.aligned
coverage = SAMTOOLS_COVERAGE.out.coverage
multiqc  = ch_multiqc_files
```

### Branch on Coverage Metrics

Parse each coverage TSV from `MAPPING` in `workflows/readmap.nf` and branch it immediately:

```groovy
ch_mapping_qc = MAPPING.out.coverage
    .map { meta, coverage_tsv ->
        def coverage = coverage_tsv.splitCsv(header: true, sep: "\t")
        def depth = coverage.meandepth[0] as Float
        def breadth = coverage.coverage[0] as Float

        [meta, depth, breadth]
    }
    .branch { meta, depth, breadth ->
        pass: depth >= 30 && breadth >= 90
        fail: true
    }
```

Join passing metrics to the BAM channel. Use `ch_bam_for_downstream` for any later analysis:

```groovy
ch_bam_for_downstream = MAPPING.out.bam
    .join(ch_mapping_qc.pass)
    .map { meta, bam, depth, breadth ->
        [meta, bam]
    }
```

Label both branches and collect every result in one report:

```groovy
ch_mapping_qc_rows = ch_mapping_qc.pass
    .map { meta, depth, breadth ->
        [meta, depth, breadth, 'PASS']
    }
    .mix(
        ch_mapping_qc.fail.map { meta, depth, breadth ->
            [meta, depth, breadth, 'FAIL']
        }
    )

ch_mapping_qc_report = ch_mapping_qc_rows.collectFile(
    name: 'mapping_qc_summary.tsv',
    seed: 'sample\tmean_depth\tcoverage_percent\tstatus',
    newLine: true,
    sort: true,
    storeDir: "${params.outdir}/qc"
) { meta, depth, breadth, status ->
    ['mapping_qc_summary.tsv', "${meta.id}\t${depth}\t${breadth}\t${status}"]
}

ch_multiqc_files = ch_multiqc_files.mix(ch_mapping_qc_report)
```

Wrap the parsing, branching, join, and report blocks after `MAPPING` in a second `if (!params.skip_qc)` conditional. When `params.skip_qc` is true, use `MAPPING.out.bam` directly and do not create the mapping-QC report:

```groovy
ch_bam_for_downstream = MAPPING.out.bam
```

!!! note "Production Thresholds"
    The values `30` and `90` keep this exercise focused on parsing and branching. Define thresholds as validated pipeline parameters in a production workflow.

## 5: Configure and Test nf-test

### Update `nf-test.config`

The root-level [`nf-test.config`](https://www.nf-test.com/docs/configuration/)
already exists in the starting repository and is loaded automatically by
`nf-test test`. Replace its contents to define the workshop test location and
default profile:

```groovy title="nf-test.config"
config {
    testsDir "tests"
    workDir ".nf-test"
    configFile "tests/nextflow.config"
    profile "singularity"

    ignore = [
        'modules/nf-core/**/tests/*',
        'subworkflows/nf-core/**/tests/*',
    ]

    requires (
        "nf-test": "0.9.5"
    )

    plugins {
        load "nft-utils@0.0.3"
    }
}
```

Add `.nf-test/` and `.nf-test.log` to `.gitignore`. In
`tests/nextflow.config`, set the test-only reference:

```groovy
params {
    reference = 'https://raw.githubusercontent.com/nf-core/test-datasets/viralrecon/genome/MN908947.3/primer_schemes/artic/nCoV-2019/V1200/nCoV-2019.reference.fasta'
}
```

Create `tests/samplesheet_test.csv` from the header and the FASTQ (URL) rows in
`assets/samplesheet_test_full.csv`. The FASTQ paths are remote URLs, so the
test can use the samplesheet directly.

Add the nondeterministic CRAM and CRAI outputs to `tests/.nftignore`; the test
still snapshots the stable mapping, SAMtools, and MultiQC outputs:

```text
minibwa/*.{cram,crai}
```

### Add the `--skip_qc` Integration Test

Create `tests/skip_qc.nf.test`:

```groovy
nextflow_pipeline {

    name "Test pipeline with QC disabled"
    script "../main.nf"
    tag "pipeline"

    test("Params: --skip_qc") {

        when {
            params {
                input = "${projectDir}/tests/samplesheet_test.csv"
                outdir = "$outputDir"
                skip_qc = true
            }
        }

        then {
            def stable_outputs = getAllFilesFromDir(
                params.outdir,
                ignoreFile: 'tests/.nftignore'
            )

            assertAll(
                { assert workflow.success },
                {
                    assert !new File(
                        "${params.outdir}/qc/mapping_qc_summary.tsv"
                    ).exists()
                },
                {
                    assert snapshot(
                        workflow.trace.succeeded().size(),
                        stable_outputs
                    ).match()
                }
            )
        }
    }

    test("Params: --skip_qc - stub") {

        options "-stub"

        when {
            params {
                input = "${projectDir}/tests/samplesheet_test.csv"
                outdir = "$outputDir"
                skip_qc = true
            }
        }

        then {
            def stable_outputs = getAllFilesFromDir(
                params.outdir,
                ignoreFile: 'tests/.nftignore'
            )

            assertAll(
                { assert workflow.success },
                {
                    assert !new File(
                        "${params.outdir}/qc/mapping_qc_summary.tsv"
                    ).exists()
                },
                {
                    assert snapshot(
                        workflow.trace.succeeded().size(),
                        stable_outputs
                    ).match()
                }
            )
        }
    }
}
```

Create and review the snapshots. Rerun the test:

```bash
nf-test test tests/skip_qc.nf.test --update-snapshot
git diff -- tests/skip_qc.nf.test.snap
nf-test test tests/skip_qc.nf.test
```

The test verifies the complete pipeline path, not only one process. This is integration testing: it confirms that the `--skip_qc` option still produces a successful workflow without the mapping-QC report.

### Automate Linting and Tests with CI

The nf-core pipeline template includes [**GitHub Actions**](# "Automated jobs run by GitHub in response to repository events") workflows under `.github/workflows/`. These YAML files define their triggers under `on` and their automated tasks under `jobs`.

| Template workflow                    | Purpose                                                                                                                             | Local equivalent used in this workshop                  |
| ------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------- |
| `.github/workflows/linting.yml`      | Runs nf-core lint checks automatically for configured repository events, including pull requests.                                  | `nf-core pipelines lint`                                |
| `.github/workflows/nf-test.yml`      | Runs the pipeline's minimal nf-test suite automatically for pull requests and published releases to detect breaking changes.        | `nf-test test tests/skip_qc.nf.test`                  |

The [nf-core lint documentation](https://nf-co.re/docs/nf-core-tools/cli/pipelines/lint) describes the local lint command as running the same checks used in automated continuous integration. The nf-core 4.0.2 [`nf-test.yml` specification](https://nf-co.re/tools/docs/4.0.2/pipeline_lint_tests/actions_nf_test) documents its required triggers and Nextflow-version test matrix.

These files configure GitHub Actions and run automatically when the repository is hosted on GitHub. Projects hosted elsewhere (e.g. GitLab) require an equivalent CI configuration; translating the workflows is outside the scope of this workshop.

## 6: Validate the Pipeline and Tune Resources

### Verify SRA Software Versions

The installed SRA modules and existing nf-core modules publish tuples to the `versions` topic. Keep the pipeline's existing topic collection and software-version YAML generation.

After a successful run, confirm that the new tools are present:

```bash
grep -E 'SRATOOLS_PREFETCH|SRATOOLS_FASTERQDUMP' \
    testing/test_full/pipeline_info/readmap_software_mqc_versions.yml
```

### Lint the Schema, Tests, and Pipeline

```bash
nf-core pipelines schema lint
nf-test test tests/skip_qc.nf.test
nf-core pipelines lint --show-passed
```

Review warnings before changing code or snapshots. Do not use automatic fixes without first inspecting the reported problem.

### Document the New Behavior

Update:

- `README.md` with a short description and runnable example
- `docs/usage.md` with the four-column samplesheet, SRA requirements, and `--skip_qc`
- `docs/output.md` with `mapping_qc_summary.tsv` and the software-version report
- Stabilize containers in a designated `NXF_SINGULARITY_CACHEDIR` for reproducibility

Document that live SRA input needs network access and temporary storage.

### Tune Resources from Execution Metrics

Run the pipeline with execution records:

```bash
export NXF_SINGULARITY_CACHEDIR="/path/to/group/storage/myorg-readmap-containers"

nextflow run . \
    -profile singularity,hpc \
    --input samplesheet.csv \
    --reference reference.fasta \
    -with-report results/pipeline_info/execution_report.html \
    -with-trace results/pipeline_info/execution_trace.txt \
    -with-timeline results/pipeline_info/execution_timeline.html \
    -with-dag results/pipeline_info/pipeline_dag.html

# Remove write to stabilize containers
chmod a-w,a+r,a+x -R /path/to/group/storage/myorg-readmap-containers
```

!!! tip "Singularity Cache Storage"
    Scratch storage is regularly cleared on most HPC systems, including
    locations where Nextflow may cache Singularity containers. For production
    pipelines, save containers in shared group or project storage so all group
    members can use the same container directory. A home directory may be used
    instead, but containers should be removed when no longer needed.

Review elapsed time, peak memory, CPU use, retries, and temporary storage for prefetch, fasterq-dump, fastp, mapping, and SAMtools coverage.

![Resource optimization feedback loop](images/nextflow/resource_optimization.png)

Tune named processes in `conf/hpc.config` using the observed values:

```groovy title="conf/hpc.config"
process {
    withName: 'SRATOOLS_PREFETCH' {
        cpus   = 1
        memory = 1.GB
        time   = 30.min
    }

    withName: 'SRATOOLS_FASTERQDUMP' {
        cpus   = 4
        memory = 2.GB
        time   = 1.h
        disk   = 5.GB
    }

    withName: 'FASTP' {
        cpus   = 2
        memory = 3.GB
        time   = 1.h
    }

    withName: 'MINIBWA_MAP' {
        cpus   = 8
        memory = 2.GB
        time   = 1.h
    }
}
```

These are the values obtained from the staged workshop data. Treat them as a
worked example, rerun the same input after each change, and compare its trace
with the previous run before applying values to a different workload.

## Related Training

- Compare all available courses and reference articles in the [Nextflow training overview](index.md).
- For instruction on modules, workflows, schemas, and nf-core templates, see [*Writing Bioinformatics Workflows in Nextflow*](writing-bioinformatics-workflows-in-nextflow.md).

## Completion Checklist

- [x] The starting pipeline passed before changes were made.
- [x] Work was performed on a feature branch.
- [x] Each samplesheet row accepts exactly one local FASTQ or SRR source.
- [x] Pinned prefetch and fasterq-dump modules are recorded in `modules.json`.
- [x] Local and SRA reads produce the same `[meta, reads]` structure.
- [x] Mapping coverage is split into pass and fail branches.
- [x] `mapping_qc_summary.tsv` contains all evaluated samples.
- [x] The `--skip_qc` real and stub integration tests pass.
- [x] SRA tool versions appear in the software-version report.
- [x] Schema, nf-test, and nf-core lint checks pass.
- [x] README, usage, and output documentation describe the new behavior.
- [x] Resource requests are based on execution reports and traces.

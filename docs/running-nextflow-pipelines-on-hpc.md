# Running Nextflow Pipelines on HPC

This course introduces Nextflow and nf-core through the operation of a complete viral genomics pipeline on an HPC cluster. It focuses on how Nextflow coordinates workflow execution across HPC resources and how to diagnose, review, and clean completed runs. Familiarity with shell commands and HPC concepts is helpful; prior Nextflow knowledge is not expected.

**Topics covered:**

- Workflows, workflow management systems, and core Nextflow concepts
- Nextflow execution and runtime best practices on HPC
- nf-core pipelines, containers, and test profiles
- Pipeline troubleshooting and Nextflow support resources
- Nextflow work-file cleanup

Participants focused on pipeline development can use [*Writing Bioinformatics Workflows in Nextflow*](writing-bioinformatics-workflows-in-nextflow.md). Developers maintaining code written for earlier Nextflow releases should consult [*Navigating Strict Syntax in Nextflow 26*](navigating-strict-syntax-nextflow-26.md).

## Prepare the Training Environment

### 1. Connect to the HPC Cluster

1. Open a terminal application such as PuTTY, Visual Studio Code, or NoMachine.
2. Connect to the cluster login node using [**Secure Shell (SSH)**](# "A protocol for secure remote shell access") or a saved session:

   ```bash
   ssh <username>@<hpc_login_node>
   ```

3. Start an [**interactive session**](# "A scheduled shell session on a compute node") with your scheduler's command:

   ```bash
   # SLURM
   srun --pty bash

   # SGE
   qlogin
   ```

!!! note "No HPC Cluster?"
    The exercises can also be completed on a Linux workstation with Singularity/Apptainer installed. Omit the institutional profile and scheduler commands to run tasks with the local executor.

!!! danger "Do Not Run Nextflow on the Head Node"
    Run all Nextflow commands in an interactive session or a submitted HPC job.

### 2. Stage Directories and Install Software

1. Create and enter a dated working directory:

   ```bash
   mkdir -p ~/TRAINING/intro_to_nextflow_$(date +%m_%d_%Y)
   cd ~/TRAINING/intro_to_nextflow_$(date +%m_%d_%Y)
   ```

2. Install the pinned software and set the Nextflow version explicitly.

    Install Nextflow by following the [Nextflow installation guide](https://docs.seqera.io/nextflow/install). Nextflow requires Java 17 or later. The self-install steps are:

    ```bash
    curl -s https://get.nextflow.io | bash
    chmod +x nextflow
    mkdir -p $HOME/.local/bin/
    mv nextflow $HOME/.local/bin/
    export NXF_VER='26.04.4'   # Run the tested Nextflow version
    ```

    Ensure `$HOME/.local/bin` is on your `PATH` (e.g. add `export PATH="$PATH:$HOME/.local/bin"` to `~/.bashrc`). `NXF_VER` makes the launcher download and run the pinned version.

    Install nf-core tools by following the [nf-core tools installation guide](https://nf-co.re/docs/get_started/environment_setup/nf-core-tools), for example with pip in a Python (3.8+) virtual environment:

    ```bash
    python3 -m venv ~/venvs/nf-core
    source ~/venvs/nf-core/bin/activate
    pip install nf-core==4.0.2
    ```

    If your cluster provides [**environment modules**](# "Versioned software packages provided on an HPC system"), `module load nextflow/26.04.4 nf-core/4.0.2` is an alternative. Module names and available versions vary by system; run `module avail nextflow` to list them.

3. Confirm the versions:

   ```bash
   nextflow -version
   nf-core --version
   ```

4. Direct Nextflow cache and temporary files to scratch storage as described in [Override Cache and Temporary Paths](#override-cache-and-temporary-paths).

!!! warning "Pinned Training Environment"
    This training was created and tested with Nextflow v26.04.4 and nf-core tools 4.0.2. Different versions may change command behavior or output. When using environment modules, if module-cache errors occur, rerun the module command with `module --ignore_cache load`.

### 3. Download viralrecon

The practical exercises use nf-core/viralrecon 3.0.0. During live training, begin the pipeline and Singularity image download at the start of setup because it may take several minutes.

1. Download viralrecon with containers: `nf-core pipelines download nf-core/viralrecon -r 3.0.0`
   - If the download fails during live training, ask the instructor for the location of a pre-downloaded copy.
2. Select `singularity`, `amend`, and `none` from the prompts.
   - Use the arrow keys and `Enter` to proceed through the prompts.
   - Wait for all images to finish downloading.

## Bioinformatics Workflows

A [**bioinformatics workflow**](# "An automated sequence of computational analysis steps"), also called a pipeline, is a sequence of computational tasks that processes and analyzes biological data. Workflows range from small analyses of one dataset to large pipelines that process many samples and large data volumes.

Workflows are often implemented by chaining scripts written in general-purpose languages (e.g. Bash or Python). As workflow size and branching complexity increase, coordinating data flow, computational resource requests, and software dependencies becomes increasingly difficult. Workflow management systems address these challenges by standardizing execution, resource specification, and reproducibility.

![](images/assembly_line.png){ width="700" }

Each assembly-line step represents one bioinformatics process, while the complete sequence represents a workflow or pipeline.

## Workflow Management Systems

A [**workflow management system (WfMS)**](# "Software that schedules and coordinates the tasks in a computational workflow") coordinates multi-step pipelines, including task scheduling, monitoring, and input and output management. Examples include Snakemake, Galaxy, and Nextflow.

Workflow management systems provide features that support pipeline development, execution, and sharing, including:

- [**Resource allocation**](# "Assignment of CPU, memory, and run time to computational tasks") and integration with local, HPC, and cloud execution backends

- [**Software management**](# "Definition and provisioning of software and its dependencies") through containers or Conda environments

- [**Portability and interoperability**](# "The ability to run and exchange workflows across computing environments")

- [**Reproducible execution**](# "Consistent execution from the same inputs, software, and settings") through separate configuration, containerized processes, and provenance tracking

- [**Resume capability**](# "The ability to continue a workflow by reusing successfully completed cached tasks") after interruption

![](images/bioinfo_workflows.png){ width="780" }

> Wratten, L., Wilm, A. & Göke, J. Reproducible, scalable, and shareable analysis pipelines with bioinformatics workflow managers. Nat Methods 18, 1161–1168 (2021). https://doi.org/10.1038/s41592-021-01254-9

## Nextflow

![](images/what_is_nextflow.png){ width="780" }

[**Nextflow**](# "A dataflow workflow system for scalable and reproducible pipelines") provides a [**domain-specific language (DSL)**](# "A language specialized for a particular problem domain") for defining workflows and a runtime engine that schedules and monitors their execution across computing environments.

Key Nextflow features include:

- **Language-agnostic tasks**: Pipeline tasks can invoke tools and scripts written in any language (e.g. Bash, Python, R) while Nextflow manages execution and dependencies.

- **Modular pipeline structure**: Processes and workflows are defined using a consistent syntax that supports reuse and rapid iteration during development.

- **Software environment support**: Integrates container technologies (e.g. Docker, Singularity/Apptainer) and Conda environments to improve reproducibility.

- **Portability across platforms**: Separates workflow logic from execution configuration, enabling the same pipeline to run on local systems, HPC schedulers, or cloud backends with minimal changes.

- **Dataflow-driven parallelism**: Uses a dataflow model in which tasks begin when required inputs are available, enabling parallel execution when dependencies permit.

- **Caching and resume capability**: Tracks intermediate results and supports resuming runs from the last completed tasks when execution is interrupted.

### Groovy

![](images/groovy.png){ width="500" }

Nextflow is its own domain-specific language, implemented with [**Groovy**](# "A programming language in the Java ecosystem"), which extends Java. Nextflow has distinct syntax and an execution model designed for dataflow workflows. Bioinformatics analysis tasks can still invoke code written in languages such as Python, Perl, and R.

!!! note "Nextflow and Groovy Terminology"
    Refer to source in Nextflow workflow files as “Nextflow code.” Use “Groovy” only when discussing the underlying language or Groovy-specific expressions used by Nextflow.

Although Nextflow is implemented in Groovy, extensive Groovy expertise is not required for effective pipeline development. Nextflow processes can invoke tools and scripts written in many languages, allowing workflow logic to be implemented using languages of the developer's choice. The most critical Nextflow-specific skills involve defining processes and applying channel operations using Nextflow functions. For Groovy operations commonly used in production pipelines, nf-core pipelines and [Nextflow documentation](https://training.nextflow.io/2.1/basic_training/groovy/) provide useful reference implementations.

## Process Modules and Channels

Nextflow workflows contain [**process modules**](# "Reusable process definitions stored in separate files") and [**channels**](# "Asynchronous data streams that connect processes and operators").

![](images/workflow_process_channel_diagram.png){ width="780" }

The figure shows input data moving through sequential subworkflows and, at a lower level, channels branching into parallel processes before results are combined into a final report.

### Process Modules

Process modules are self-contained definitions of commands or code for individual analysis steps. Independent module tasks can execute concurrently when their inputs are available. Modular structure also supports rapid prototyping, concurrent development, reuse, and unit testing.

```groovy
// Module example

process HELLO_WORLD {
    input:
    val name

    output:
    path "hello_world.txt"

    script:
    """
    echo "Hello, world! My name is ${name}." > hello_world.txt
    """
}
```

!!! note "nf-core Module Location"
    nf-core-style pipelines store module files in the `modules/` directory.

### Channels

Channels connect processes and carry values asynchronously. [Nextflow channel factories](https://www.nextflow.io/docs/latest/reference/channel.html) create channels, and [channel operators](https://www.nextflow.io/docs/latest/operator.html) transform or combine their values. This dataflow model allows independent samples to run in parallel.

- Processes communicate through values emitted by channels.

- The two channel types are [**queue channels**](# "Channels that may emit multiple values, each consumed by a process task") and [**value channels**](# "Channels that hold one reusable value").

- Queue-channel values are consumed as tasks are created, while a value-channel value can be reused.

![](images/queue_value_channels.png){ width="780" }

!!! note "Channel Example"
    A read-mapping workflow may accept sequencing reads and a reference genome. The reusable reference index belongs in a value channel, while individual read files belong in a queue channel so each sample can run when its input becomes available.

### Workflow Execution

An [**executor**](# "The computing backend that runs pipeline tasks") determines where Nextflow tasks run. Common targets include local computers, HPC clusters, and cloud platforms. Nextflow supports schedulers and platforms such as Sun Grid Engine, SLURM, AWS, and Kubernetes. See the [Nextflow executor documentation](https://www.nextflow.io/docs/latest/executor.html) for the complete list.

Nextflow separates workflow logic from [**execution configuration**](# "Settings that control how and where a pipeline runs"). A configuration file or profile can adapt the same workflow to a compute cluster, cloud platform, or local computer without changing its analysis commands.

![](images/nextflow_executor.png){ width="780" }

!!! tip "Select the Appropriate Executor"
    Nextflow uses the local executor by default. Use local execution for development and small tests; submit large analyses to the HPC scheduler.

```groovy
executor {
  // Name of executor (e.g. slurm, sge = SunGridEngine)
  name = 'slurm'
  // Number of jobs that the executor can have at once
  queueSize = 12
  // How often the executor checks for jobs status
  pollInterval = '10sec'
  // How often the executor can submit jobs (here every 2 seconds)
  submitRateLimit = '2sec'
}
```

!!! warning "Executor Configuration"
    Modify executor settings only when their scheduler effects are understood. Contact your HPC support team when configuration assistance is required.

When Nextflow runs on an HPC scheduler, a submitted job script launches the Nextflow orchestrator, a [**Java Virtual Machine (JVM)**](# "The runtime environment that executes Java applications") process. The orchestrator does not run the pipeline's child processes itself; instead, it submits and monitors separate task jobs for each pipeline step. Independent task instances from the same step can run concurrently. The orchestrator tracks status, applies retries when configured, and exits when all tasks complete.

## Nextflow Best Practices on Shared HPC Systems

![](images/DCR.png){ width="420" }

### Nextflow Cache and Temporary Files

[**Scratch storage**](# "Temporary high-capacity storage for computational working files") is intended for temporary files on shared systems. Store Nextflow's [**cache**](# "Recorded task metadata and intermediate files used to resume a workflow") and temporary files under scratch storage. Many clusters provide a per-user scratch directory, often exposed as `$SCRATCH`; consult your HPC documentation for its location. Create a Nextflow directory with `mkdir -p "${SCRATCH}/nextflow"`.

!!! danger "Temporary Storage"
    Scratch storage is cleared regularly. Do not store irreplaceable inputs or final results in scratch storage.

!!! note "Configure Cache Paths"
    Set the environment variables in [Override Cache and Temporary Paths](#override-cache-and-temporary-paths) to direct Nextflow cache and temporary files to `${SCRATCH}/nextflow`. Exported variables do not persist between logins; add them to `~/.bashrc` or to each job script.

### Clean Nextflow Runs

Nextflow work directories can accumulate terabytes of intermediate data. After final outputs are verified and the run no longer needs to be resumed, use `nextflow clean` from the pipeline launch directory to remove cached work safely.

!!! tip "Preview Cleanup"
    Use `nextflow log -q` to identify a run and `nextflow clean <run_name> -dry-run` to preview its cleanup before adding `-force`.

```
# Find work directories
find ~ -type d -name "work"

# Delete every directory named "work" below the home directory
find ~/ -type d -name "work" -exec rm -rfv {} +
```

!!! danger "Broad Work-Directory Removal"
    The `find ... -exec rm` command deletes every directory named `work` below the home directory, including unrelated directories. Confirm every matched path before using it.

## Nextflow Runtime Parameters

Nextflow supports [**runtime options**](# "Command-line settings that control Nextflow itself") and [**pipeline parameters**](# "Runtime inputs that control pipeline behavior"). Runtime options use one leading hyphen, while pipeline parameters typically use two.

Common runtime options:

| Nextflow option                       | Description                                                                                                                                                                                              |
| ------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `-resume`                             | Resumes a previous run using cached results from successfully completed tasks. Use after correcting an error or interruption.                                                                            |
| `-c <path>` (alias: `-config <path>`) | Loads a Nextflow configuration file and applies its settings with high precedence, e.g. an institutional config downloaded from [nf-core/configs](https://github.com/nf-core/configs). |
| `-work-dir <path>`                    | Sets the directory used for staging and intermediate files. Overrides configuration and environment variables.                                                                                           |
| `-profile <profile_name>`             | Applies a named [**configuration profile**](# "A named set of Nextflow configuration settings"). Multiple profiles are applied in order, with later profiles taking precedence.                           |
| `-revision <key>`                     | Runs a specific pipeline revision (Git branch, tag, or commit SHA) to ensure consistent behavior across runs.                                                                                            |

### Institutional Nextflow Configuration

[nf-core/configs](https://github.com/nf-core/configs) provides public, community-maintained configuration profiles for many HPC systems. nf-core pipelines load these automatically, so a profile is selected by name with `-profile <institution>`. Search the [list of available configs](https://nf-co.re/configs) for your cluster. In this course, combine your institutional profile for scheduler execution with the `singularity` profile for containerized tasks. nf-core pipelines also provide `test` and `debug` profiles for development and troubleshooting.

!!! note "Replace `<institution>`"
    Throughout this course, replace `<institution>` with the nf-core/configs profile name for your cluster. If none exists, pass a site config with `-c <path>`, or omit the profile to use the local executor.

See the [*Nextflow HPC Config File Usage Guide*](nextflow-config-usage-guide.md) for profile descriptions, process labels, version-control guidance, and generic HPC submission templates.

## Submit Nextflow as an HPC Job

Except for small development tests, submit production runs to the cluster scheduler, e.g. with [**`sbatch`**](# "The SLURM command that submits a batch job") on SLURM or [**`qsub`**](# "The Sun Grid Engine command that submits a batch job") on SGE.

!!! warning "Match the Profile to the Cluster"
    Use an institutional profile only on the cluster it was written for. Select a queue or partition that matches the required resources; consult your HPC documentation when selecting one.

=== "SLURM"

    ```bash title="nextflow_tutorial.sh"
    #!/bin/bash
    # Nextflow sbatch script

    # SLURM resources
    #SBATCH --output=nextflow_tutorial.out
    #SBATCH --error=nextflow_tutorial.err
    #SBATCH --job-name=nextflow_tutorial
    #SBATCH --cpus-per-task=4
    #SBATCH --time=72:00:00
    #SBATCH --mem=32G
    #SBATCH --partition=<partition>

    # Nextflow must be on PATH (or: module load nextflow/26.04.4)
    export NXF_VER='26.04.4'

    # Run pipeline
    nextflow run <pipeline_directory_or_repository> \
        -revision <tag_or_commit> \
        -profile <institution>,singularity \
        -resume \
        <pipeline_parameters>
    ```

=== "SGE"

    ```bash title="nextflow_tutorial.sh"
    #!/bin/bash
    # Nextflow qsub script

    # Load global profile settings
    source /etc/profile

    # SGE resources
    #$ -o nextflow_tutorial.out
    #$ -e nextflow_tutorial.err
    #$ -N nextflow_tutorial
    #$ -pe smp 4
    #$ -l h_rt=72:00:00
    #$ -l h_vmem=32G
    #$ -q <queue>
    #$ -cwd

    # Nextflow must be on PATH (or: module load nextflow/26.04.4)
    export NXF_VER='26.04.4'

    # Run pipeline
    nextflow run <pipeline_directory_or_repository> \
        -revision <tag_or_commit> \
        -profile <institution>,singularity \
        -resume \
        <pipeline_parameters>
    ```

!!! note "Job Resources"
    Replace the placeholder values and adjust the scheduler resource directives for the analysis.

## Override Cache and Temporary Paths

Define these [**environment variables**](# "Named values that configure programs within a shell session") to direct Nextflow cache and temporary files to scratch storage. Replace `${SCRATCH}` with your scratch location if your system does not define it. Override a value with `export <variable>=<path>` or remove it with `unset <variable>`.

```bash
export NXF_WORK="${SCRATCH}/nextflow/work"
export NXF_CONDA_CACHEDIR="${SCRATCH}/nextflow/conda_cache"
export NXF_SINGULARITY_CACHEDIR="${SCRATCH}/nextflow/singularity_cache"
export NXF_TEMP="${SCRATCH}/nextflow/tmp"
```

!!! note "Inspect Nextflow Variables"
    Run `printenv | grep NXF` to display the defined Nextflow environment variables.

## Troubleshooting

Nextflow failures may originate in workflow code, task software, inputs, scheduler configuration, or the execution environment. These diagnostic files and commands support local investigation and requests to your HPC support team.

### Inspect the Work Directory

The `work` directory contains cached results and diagnostic files. Each [**task execution directory**](# "The isolated work directory for one execution of a process") is identified by a process hash. When a task fails, Nextflow reports its work directory and records the path in `.nextflow.log`.

The task execution directory contains:

- **`.command.sh`**: The command script.

- **`.command.run`**: The wrapper used to run the task.

- **`.command.out`**: The complete job standard output.

- **`.command.err`**: The complete job standard error.

- **`.command.log`**: The wrapper execution output.

- **`.command.begin`**: A file created as soon as the job is launched.

- **`.exitcode`**: A file containing the task exit code.

- All task input files (symlinks)

- All task output files

```
# Process entry from the Nextflow log
[f1/1e50e0] process > NFCORE_VIRALRECON:ILLUMINA:PREPARE_GENOME:BOWTIE2_BUILD (GCF_014621545.... [100%] 1 of 1

# Inspect "work/f1/1e50e0..." using tab completion
ls -a /path/to/scratch/nextflow/work/f1/1e50e0f676dfdcabeec6fb5dab6d85/

.command.begin                                   .command.sh
.command.err                                     .command.trace
.command.log                                     .exitcode
.command.out                                     .command.run
versions.yml
```

Run `nextflow log` to display run history, timestamps, durations, and recorded pipeline parameters.

The directory where a pipeline was launched also contains `.nextflow.log` and rotated `.nextflow.log.<n>` files. These are especially helpful when a run fails before child jobs are submitted to the scheduler.

!!! note "Run-History Location"
    Execute `nextflow log` from the directory where the pipeline was launched.

### Inspect HPC Jobs

Scheduler accounting commands report active and completed jobs, e.g. `squeue` and `sacct` on SLURM, or `qstat` and `qacct` on SGE. Use their output to determine:

- Requested resources and job configuration.

- Actual CPU, memory, and compute-time use.

- Log paths, exit codes, and executed commands.

=== "SLURM"

    ```
    # List running jobs
    squeue -u $USER

    # Inspect a running job
    scontrol show job <jobID>

    # Inspect completed jobs by ID or name
    sacct -j <jobID> --format=JobID,JobName,State,Elapsed,MaxRSS,ReqMem,AllocCPUS,ExitCode
    sacct --name=<name of job> --starttime=<YYYY-MM-DD>
    ```

=== "SGE"

    ```
    # List running jobs
    qstat

    # Inspect a running job
    qstat -f -j <jobID>

    # Inspect completed jobs by name, wildcard, or ID
    qacct -o <userID> -d <days> -j <name of job>
    ```

#### Official Resources

- [Nextflow's documentation](https://www.nextflow.io/docs/latest/index.html)

- [Nextflow Training](https://training.nextflow.io/) for structured official tutorials and exercises

- [Nextflow's troubleshooting webpage](https://nf-co.re/usage/troubleshooting)

- [nf-core GitHub repositories](https://github.com/nf-core/) and their issue trackers

!!! note "GitHub Issues"
    A GitHub account is required to open an issue. Before reporting a pipeline bug, search the repository's existing issues and follow its bug-report template.

### nf-core Community

The nf-core Slack organization provides pipeline-specific and topic-specific channels, including `#help`, `#pipelines`, `#tools`, and `#configs`. Request access through the [nf-core Slack invitation page](https://nf-co.re/join/slack). Open the [nf-core Slack workspace](https://nfcore.slack.com).

Additional community groups are listed on the [nf-core community page](https://nf-co.re/join).

### Additional Resources

For issues specific to Nextflow rather than a particular pipeline or nf-core tooling, consult the [Nextflow Gitter channel](https://gitter.im/nextflow-io/nextflow) or [Nextflow Google Group](https://groups.google.com/forum/#!forum/nextflow).

[Stack Overflow](https://stackoverflow.com/) may provide general programming guidance, although Nextflow coverage is limited.

[**Large language models (LLMs)**](# "Models that generate text from learned language patterns") may assist with log interpretation but can produce incorrect diagnoses. Remove sensitive information before sharing logs, independently verify suggestions, and provide `.nextflow.log`, `.command.sh`, `.command.log`, `.command.run`, and relevant Nextflow scripts when organizational policy permits.

### Site Resources

Search your HPC center's documentation for Nextflow knowledge-base articles, training, and troubleshooting resources.

For errors related to your HPC system, submit a ticket to your HPC support team containing:

- Share paths to all input data, HPC job scripts, config files, and any other relevant data.

- Share the path to the `work` directory that contains the log files for the failed process and the `.nextflow.log` file for the Nextflow run that errored.

## nf-core

[**nf-core**](https://nf-co.re/ "A community framework for standardized Nextflow pipelines") develops standardized Nextflow pipelines and reusable components. Its guidelines are enforced through community review and automated testing.

![](images/what_is_nf-core.png){ width="520" }

!!! warning "Interactive Session Required"
    Run practical commands from an interactive session (e.g. started with `srun --pty bash` or `qlogin`).

## nf-core tools

The [**nf-core CLI**](# "A command-line interface for running and developing nf-core pipelines and components") provides tools for pipeline use and development.

### nf-core CLI Commands

Use `nf-core --help` to see the range of nf-core tools sub-commands.

```
 Usage: nf-core [OPTIONS] COMMAND [ARGS]...

 nf-core/tools provides a set of helper tools for use with nf-core Nextflow pipelines.
 It is designed for both end-users running pipelines and also developers creating new pipelines.

 ═ Commands ═══════════════════════════════════════════════════════════════════════════════════════
 interface                         Launch the nf-core interface
 modules        m,module           Commands to manage Nextflow DSL2 modules (tool wrappers).
 pipelines      p,pipeline         Commands to manage nf-core pipelines.
 subworkflows   s,swf,subworkflow  Commands to manage Nextflow DSL2 subworkflows (tool wrappers).
 test-datasets  tds                Commands to manage nf-core test datasets.
```

## List nf-core Pipelines

The `nf-core pipelines list` command lists pipelines available from nf-core.

The output reports the latest release and local download status at the time the command runs.

```
nf-core pipelines list

┏━━━━━━━━━━━━━━━━━━━━━━━━━━━┳━━━━━━━┳━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━┳━━━━━━━━━━━━━━━━━━━━━━┓
┃ Pipeline Name             ┃ Stars ┃ Latest Release ┃        Released ┃   Last Pulled ┃ Have latest release? ┃
┡━━━━━━━━━━━━━━━━━━━━━━━━━━━╇━━━━━━━╇━━━━━━━━━━━━━━━━╇━━━━━━━━━━━━━━━━━╇━━━━━━━━━━━━━━━╇━━━━━━━━━━━━━━━━━━━━━━┩
│ funcscan                  │    89 │          2.1.0 │    4 months ago │             - │ -                    │
│ sopa                      │     1 │            dev │ from the future │             - │ -                    │
│ raredisease               │   103 │          2.6.0 │     2 weeks ago │             - │ -                    │
...
```

## Run nf-core Pipelines

!!! danger "Do Not Run Nextflow on the Head Node"
    Run Nextflow from an interactive session or a submitted HPC job.

## Find Pipeline Documentation

General and pipeline-specific documentation is available on the [nf-core website](https://nf-co.re/). Downloaded pipelines also include documentation in their `docs/` directories.

Each pipeline has a dedicated page, such as [nf-core/viralrecon](https://nf-co.re/viralrecon).

![](images/nf-core-website-preview.png){ width="780" }

Each pipeline also provides a command-line reference through `--help`:

```
nextflow run nf-core-viralrecon_3.0.0/3_0_0/ --platform illumina --input samplesheet.csv --help
```

!!! note "Pipeline Entry Point"
    `nextflow run` accepts either a pipeline directory or its entry script, such as `nf-core-viralrecon_3.0.0/3_0_0/main.nf`. Using the directory avoids depending on the entry-script filename.

## Run a Test Profile

nf-core pipelines include a [**test profile**](# "A configuration profile containing small inputs and settings for a quick integration test"). It typically loads `conf/test.config`, which defines test data and required parameters. This excerpt is from viralrecon 3.0.0:

```groovy
/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    Nextflow config file for running minimal tests
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    Defines input files and everything required to run a fast and simple pipeline test.

    Use as follows:
        nextflow run nf-core/viralrecon -profile test,<docker/singularity> --outdir <OUTDIR>

----------------------------------------------------------------------------------------
*/

params {
    config_profile_name        = 'Test profile'
    config_profile_description = 'Minimal test dataset to check pipeline function'
    ...

    // Input data to test amplicon analysis
    input              = 'https://raw.githubusercontent.com/nf-core/test-datasets/viralrecon/samplesheet/v2.6/samplesheet_test_amplicon_illumina.csv'
    platform           = 'illumina'
    protocol           = 'amplicon'
    primer_set         = 'artic'
    primer_set_version = 1

    // Genome references
    genome     = 'MN908947.3'
    kraken2_db = 'https://raw.githubusercontent.com/nf-core/test-datasets/viralrecon/genome/kraken2/kraken2_hs22.tar.gz'
    ...
}
```

When testing nf-core pipelines:

- Retain logs and record software, configuration, and input changes when investigating a failure.

- Treat the test profile as a functional integration test, not a comprehensive simulation of a production analysis.

- Confirm that databases, references, and other predefined inputs are appropriate before analyzing real data.

Run viralrecon with the test profile:

```bash
nextflow run nf-core-viralrecon_3.0.0/3_0_0/ \
    -profile <institution>,test,singularity \
    --skip_pangolin \
    --outdir test_profile_results
```

!!! tip "Test Before Using Analysis Data"
    Run the test profile before supplying analysis data. nf-core test profiles are intended to complete within approximately five minutes under their supported environments.

!!! note "viralrecon 3.0.0 Pangolin Step"
    These viralrecon 3.0.0 exercises use `--skip_pangolin` because the Pangolin container bundled with this pinned revision does not complete successfully in the training environment.

## Download Pipelines for Offline Use

By default, Nextflow may retrieve pipeline code, configuration, and containers when a run starts. This behavior is unsuitable for systems without network access and can introduce unrecorded changes between runs.

The `nf-core pipelines download` command retrieves files required for offline execution. Pin the pipeline release with `-r` or `--release`.

```
nf-core pipelines download nf-core/viralrecon -r 3.0.0
```

!!! note "Setup Download"
    Do not repeat this command if the pipeline was downloaded during setup.

!!! tip "Download Options"
    Select `amend` for the Singularity image option so the downloaded pipeline uses the existing image cache. Include the nf-core institutional configuration files so `-profile <institution>` also works on compute nodes without network access.

## Create a Samplesheet

The training data are four paired-end SARS-CoV-2 shotgun (SISPA) samples from the public [nf-core/test-datasets](https://github.com/nf-core/test-datasets/tree/viralrecon/illumina/sispa) repository. Nothing needs to be downloaded: Nextflow automatically stages remote files referenced by URL (e.g. `https://`) when a task needs them.

viralrecon accepts a [**samplesheet**](# "A comma-separated table describing samples and their input files") with the columns `sample,fastq_1,fastq_2`. Generate the file with shell tools to produce consistent line endings and avoid hidden control characters.

```bash
base='https://raw.githubusercontent.com/nf-core/test-datasets/viralrecon/illumina/sispa'
echo 'sample,fastq_1,fastq_2' > viralrecon_training.csv
for id in SRR11140744 SRR11140746 SRR11140748 SRR11140750; do printf '%s,%s,%s\n' "$id" "${base}/${id}_R1.fastq.gz" "${base}/${id}_R2.fastq.gz"; done >> viralrecon_training.csv
```

!!! note "Generate Clean CSV Files"
    `echo` writes the CSV header, and `printf` produces consistently formatted sample rows.

## Run Training Data

After the test profile succeeds, run the pinned pipeline with the supplied training data.

=== "SLURM"

    ```bash title="viralrecon_training.sh"
    #!/bin/bash
    #SBATCH --output=viralrecon_training.out
    #SBATCH --error=viralrecon_training.err
    #SBATCH --job-name=viralrecon_training
    #SBATCH --cpus-per-task=4
    #SBATCH --time=72:00:00
    #SBATCH --mem=32G
    #SBATCH --partition=<partition>

    # Nextflow must be on PATH (or: module load nextflow/26.04.4)
    export NXF_VER='26.04.4'

    # Run viralrecon pipeline for Illumina shotgun sequencing
    nextflow run nf-core-viralrecon_3.0.0/3_0_0/ \
        -profile <institution>,singularity \
        -with-report 'viralrecon_execution_report.html' \
        -resume \
        --input viralrecon_training.csv \
        --platform 'illumina' \
        --protocol 'metagenomic' \
        --genome 'MN908947.3' \
        --skip_pangolin \
        --outdir viralrecon_training
    ```

    Submit the script with `sbatch viralrecon_training.sh`, or run it from an existing interactive session with `bash viralrecon_training.sh`.

=== "SGE"

    ```bash title="viralrecon_training.sh"
    #!/bin/bash
    source /etc/profile

    #$ -o viralrecon_training.out
    #$ -e viralrecon_training.err
    #$ -N viralrecon_training
    #$ -pe smp 4
    #$ -l h_rt=72:00:00
    #$ -l h_vmem=32G
    #$ -q <queue>
    #$ -cwd

    # Nextflow must be on PATH (or: module load nextflow/26.04.4)
    export NXF_VER='26.04.4'

    # Run viralrecon pipeline for Illumina shotgun sequencing
    nextflow run nf-core-viralrecon_3.0.0/3_0_0/ \
        -profile <institution>,singularity \
        -with-report 'viralrecon_execution_report.html' \
        -resume \
        --input viralrecon_training.csv \
        --platform 'illumina' \
        --protocol 'metagenomic' \
        --genome 'MN908947.3' \
        --skip_pangolin \
        --outdir viralrecon_training
    ```

    Submit the script with `qsub viralrecon_training.sh`, or run it from an existing interactive session with `bash viralrecon_training.sh`.

### Pipeline Parameters

Unlike the predefined test profile, this command supplies analysis inputs and settings explicitly.

!!! note "Option Syntax"
    Nextflow runtime options use one leading hyphen. Pipeline-specific parameters use two.

| Nextflow/Pipeline parameter | Description                                                                                                                                                                                                               |
| --------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `-resume`                   | Reuses cached results from successfully completed tasks.                                                                                                                                                                   |
| `-profile`                  | Applies the institutional profile (executor and resource settings) and the Singularity container profile.                                                                                                                 |
| `-config`                   | Loads an additional configuration file, e.g. a site config not available in nf-core/configs.                                                                                                                               |
| `-work-dir`                 | Sets the directory for cached process files; use scratch storage.                                                                                                                                                          |
| `-r`                        | Selects a pipeline revision.                                                                                                                                                                                               |
| `-with-report`              | Generates an execution report.                                                                                                                                                                                             |
| `--input`                   | Specifies the viralrecon CSV samplesheet.                                                                                                                                                                                  |
| `--platform`                | Specifies `illumina` or `nanopore`.                                                                                                                                                                                        |
| `--protocol`                | Specifies `metagenomic` or `amplicon`.                                                                                                                                                                                     |
| `--genome`                  | Selects the target reference genome.                                                                                                                                                                                       |
| `--kraken2_db`              | Specifies a Kraken2 database for host-read removal.                                                                                                                                                                        |
| `--skip_pangolin`           | Skips the Pangolin step required by this viralrecon 3.0.0 training configuration.                                                                                                                                          |
| `--outdir`                  | Sets the output directory.                                                                                                                                                                                                 |

Example output:

```
-[nf-core/viralrecon] 3/4 samples passed Bowtie2 1000 mapped read threshold:
    19990: SRR11140744
    14392: SRR11140746
    16894: SRR11140748
-
-[nf-core/viralrecon] 1 samples skipped since they failed Bowtie2 1000 mapped read threshold:
    738: SRR11140750
-
-[nf-core/viralrecon] Pipeline completed successfully-
Completed at: 12-Oct-2023 15:30:54
Duration    : 3m 44s
CPU hours   : 0.7 (54.8% cached)
Succeeded   : 100
Cached      : 51
```

Nextflow output records pipeline options, file and database paths, and execution status. A line such as `executor > slurm` or `executor > sge` indicates that tasks are running through the cluster scheduler.

### Inspect Parent and Child HPC Jobs

Nextflow runs in a [**Java Virtual Machine (JVM)**](# "The runtime environment that executes Java applications") within the parent scheduler job. That JVM submits each process task as a separate scheduler job. Increasing memory for the parent job therefore does not correct a memory failure in a child task; update the affected process resource request instead.

Run `squeue -u $USER` (SLURM) or `qstat` (SGE) while the workflow is active to inspect the parent and child jobs. Example SGE output:

```
job-ID     prior   name       user         state submit/start at     queue                          jclass                         slots ja-task-ID
------------------------------------------------------------------------------------------------------------------------------------------------
   3172011 0.54048 nf-NFCORE_ user         r     10/04/2023 15:49:06 all.q@node232.example.org                                      12
   3172012 0.54048 nf-NFCORE_ user         r     10/04/2023 15:49:06 all.q@node270.example.org                                      12
   3172013 0.54048 nf-NFCORE_ user         r     10/04/2023 15:49:06 all.q@node242.example.org                                      12
   3171469 0.52758 viralrecon user         r     10/04/2023 15:47:14 all.q@node245.example.org                                       8
   3172009 0.52113 nf-NFCORE_ user         r     10/04/2023 15:49:05 all.q@node246.example.org                                       6
   3172010 0.52113 nf-NFCORE_ user         r     10/04/2023 15:49:05 all.q@node241.example.org                                       6
   3147432 0.50500 QLOGIN     user         r     10/04/2023 12:19:36 interactive.q@node231.example                                    1
```

!!! tip "Execution Report"
    The report generated by `-with-report` associates job identifiers and resource-use metrics with each task. Use it to locate scheduler records and optimize resource requests.

This JVM error indicates insufficient memory or process limits for the parent Nextflow job. Increase the parent job request only when this error originates from the JVM rather than a child task:

```
# There is insufficient memory for the Java Runtime Environment to continue.
# Native memory allocation (malloc) failed to allocate 329376 bytes for Chunk::new
# An error report file with more information is saved as:
# /home/user/nextflow_training/hs_err_pid68646.log
[17.972s][warning][os,thread] Failed to start thread "Unknown thread" - pthread_create failed (EAGAIN) for attributes: stacksize: 1024k, guardsize: 0                                     k, detached.
[17.973s][warning][os,thread] Failed to start the native thread for java.lang.Thread "Actor Thread 40"
[17.973s][warning][os,thread] Failed to start thread "Unknown thread" - pthread_create failed (EAGAIN) for attributes: stacksize: 1024k, guardsize: 0                                     k, detached.
[thread 72776 also had an error]
[17.999s][warning][os,thread] Failed to start the native thread for java.lang.Thread "Actor Thread 41"
[thread 72787 also had an error]
unable to create native thread: possibly out of memory or process/resource limits reached
```

## Clean Nextflow Work Files

![Delete, Compress, Regenerate!](images/DCR_thumbnail.png){ width="220" style="display: block; margin: 0 auto;" }

Nextflow work directories can accumulate large intermediate files such as BAM and FASTQ. After the final outputs have been verified and a run no longer needs to be resumed, remove its cached work files with [`nextflow clean`](https://docs.seqera.io/nextflow/reference/cli#clean "Removes cache and work directories from previous executions").

```bash
# List recorded runs
nextflow log -q

# Preview cleanup for a selected run
nextflow clean <run_name> -dry-run

# Delete the latest recorded run
nextflow clean -force

# Delete temporary work files but retain the run history and metadata
nextflow clean <run_name> -keep-logs -force
```

If `<run_name>` is omitted, `nextflow clean` targets the latest recorded run.

!!! danger "Remove All Nextflow Work Files"
    Deleting the entire Nextflow scratch directory removes cached work files for every run and prevents those runs from being resumed. Confirm that no active Nextflow jobs use the directory before removing it.

```bash
rm -r -- "${SCRATCH}/nextflow"
```

## Related Training

- For pipeline development, see [*Writing Bioinformatics Workflows in Nextflow*](writing-bioinformatics-workflows-in-nextflow.md).
- For production-oriented testing, dataflow, and resource tuning, see [*Engineering Production-Ready Nextflow Pipelines*](engineering-production-ready-nextflow-pipelines.md).
- Compare all available courses and reference articles in the [Nextflow training overview](index.md).

## Completion Checklist

- [x] Nextflow and nf-core were installed or loaded at the pinned training versions (Nextflow v26.04.4, nf-core tools 4.0.2).
- [x] Nextflow commands were run from an interactive session or submitted HPC job, not the head node.
- [x] The pinned viralrecon pipeline and its Singularity containers were downloaded or located.
- [x] The viralrecon test profile completed successfully.
- [x] A valid samplesheet was created for the supplied training data.
- [x] The training-data run was submitted with the institutional configuration and profiles.
- [x] Parent and child jobs, logs, and task work directories were inspected.
- [x] Pipeline results and the execution report were reviewed.
- [x] Required outputs were retained or archived before temporary work files were removed.

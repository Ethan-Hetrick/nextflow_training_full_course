# Advanced Nextflow: Pipeline Development Workshop

This workshop develops Nextflow coding skills and demonstrates how to use nf-core command-line tools to create an nf-core style Nextflow pipeline that follows industry-standard best practices, including modular design and portability. Participants gain hands-on experience with Nextflow code and nf-core community resources while building a genome assembly pipeline. Completion of an introductory Nextflow course, such as [*Running Nextflow Pipelines on HPC*](running-nextflow-pipelines-on-hpc.md), is required, but prior Nextflow scripting experience is not required.

---

## Set up

### Step 1: Connect to the HPC Cluster

1. Launch a terminal application (e.g. PuTTy/VScode/NoMachine)
2. `ssh <username>@<hpc_login_node>` or launch a saved session to the cluster
3. Start an interactive session (e.g. `srun --pty bash` on SLURM or `qlogin` on SGE)

### Step 2: Stage directories and load modules

1. Create a working directory for the training session (e.g. `mkdir -p ~/TRAINING/nextflow_pipeline_development_$(date +%m_%d_%Y)`)
2. Change into the directory: `cd ~/TRAINING/nextflow_pipeline_development_$(date +%m_%d_%Y)`
3. Install or load these pinned Nextflow and nf-core versions:
   - Conda: `conda create -n nf-advanced -c conda-forge -c bioconda nextflow=25.10.4 nf-core=3.5.2` then `conda activate nf-advanced`
   - Or environment modules, if your cluster provides them: `module load nextflow/25.10.4 nf-core/3.5.2`
   - Run `nextflow -version` and `nf-core --version` to confirm that the correct versions are loaded

---

## Part 1: Initialize an nf-core Pipeline Template

### Learning objectives

- Learn how to create an nf-core style Nextflow pipeline template
- Explore modules and template files available through nf-core
- Understand how to use `schema build`, `schema lint`, and `modules` nf-core tools sub-commands

### Project Background

This workshop creates an nf-core style pipeline using nf-core tools and concepts from introductory Nextflow training. The pipeline has 4 main steps, plus one optional extension:

1. QC fastq files using FastQC
2. Assemble reads using Shovill using either SPAdes or SKESA as the base assembler
3. Generate assembly statistics using QUAST
4. Create a comprehensive MultiQC report
5. (Optional) Output number of reads to stdout from each sample with a local module

![Workflow schematic](images/build_nfcore_pipeline_schema.png){ width="700" style="display: block; margin: 0 auto;" }

!!! tip
Successful pipeline development projects begin with a workflow schematic like the one above. Refer to [nf-core examples and templates](https://nf-co.re/docs/community/brand/workflow-schematics) as a good starting point.

#### Samplesheet creation

Create a samplesheet with the following headers.

```
# Download public test reads from nf-core/test-datasets
mkdir -p data
base='https://raw.githubusercontent.com/nf-core/test-datasets/viralrecon/illumina/sispa'
for id in SRR11140744 SRR11140746 SRR11140748 SRR11140750; do for read in R1 R2; do curl -fsSL -o "data/${id}_${read}.fastq.gz" "${base}/${id}_${read}.fastq.gz"; done; done

# Create the csv file with the appropriate headers
echo "sample,fastq_1,fastq_2" > tutorial_samplesheet.csv

# Append sample names and paths using a for loop on the data directory
for f in "$PWD"/data/*R1.fastq.gz; do echo "$(basename -s _R1.fastq.gz -a $f),$f,$(echo $f | sed 's/_R1/_R2/')"; done >> tutorial_samplesheet.csv
```

### Create the template

The `nf-core pipelines create` command creates an nf-core style Nextflow pipeline template with a standard file structure, useful built-in functions, and compatibility with other `nf-core` sub-commands. Run `nf-core pipelines create --help` for available options.

nf-core parameters can be supplied with command line options, in yaml format using `--template-yaml`, or through the interactive prompts launched by `nf-core create`. This training uses the interactive prompts. Run `nf-core pipelines create` and select the options below:

1. Select “Custom”
2. Fill out workflow name, authors and description

   - GitHub organisation: "myorg"
   - Workflow name: "tutorialAssemblyWf"
   - Description: "Demo genome assembly pipeline"
   - Authors: "<Participant Name>"

!!! warning
Adding special characters such as "-" in workflow names may cause errors in certain versions of Nextflow. Use camel case variable naming conventions to avoid errors.

3. On the next screen, select “Toggle all features” to toggle off all features,and then re-toggle the following features:

   - Use nf-core components
   - Use multiqc
   - Use fastqc
   - Use nf-schema

4. Select "Continue" then "Finish"
5. Then select “Finish without creating a repo” then “Close”

!!! note
Zooming out or scrolling may be required to view all options.

### Managing pipeline parameters

The nf-core style file system is complex, which can make parameter management challenging because parameters are configured in multiple files. The `nf-core schema` command provides options to manage pipeline parameters without manually modifying large `.json` files. Run the following command to open the schema builder website.

```
# Change into the pipeline directory to execute nf-core command line tools
cd myorg-tutorialassemblywf

# Configure pipeline parameters
nf-core pipelines schema build
```

Type `y` and press `Enter` to open the web builder when prompted.

!!! note
`ctrl+click` the link next to `Opening URL:`. The URL usually does not open automatically; the `xdg-open` error/warning can be ignored.

Create a new parameter named `use_skesa`. **Set this parameter as `Type=boolean`, `Default=False`, and make sure both `Required` and `Hide` are <u>unchecked</u>.**

![nf-core schema builder website](images/nfcore_schema_website.png){ width="1000" }

!!! note
    Skip steps 1 and 2 when using nf-core versions >=3.0 because the fasta parameter can now be toggled off.

!!! warning
    If a long error message resulting in the Python error `TypeError: 'NoneType' object is not iterable` appears, verify that the correct version of nf-core tools is loaded. The "Reference genome options" should be removed from the Nextflow schema. Newer nf-core tools versions do this automatically and output `WARNING  Removing empty group: 'reference_genome_options'`.

After exiting the webpage, the nf-core command should finish shortly.

```
INFO     Writing schema with 26 params: './myorg-tutorialassemblywf/nextflow_schema.json'
```

### Validating pipeline parameters

`nf-core pipelines schema lint <pipeline schema>` validates pipeline parameters and checks consistency across files such as `nextflow.config` and `nextflow_schema.json`. Run the following command.

```
nf-core pipelines schema lint ./myorg-tutorialassemblywf/nextflow_schema.json
```

`lint` reports that `use_skesa` is not defined as a parameter in `nextflow.config`.

```
INFO     [PASS] Default parameters match schema validation
INFO     [FAIL] Invalid default parameters found:
           --use_skesa: Not in pipeline parameters. Check `nextflow.config`.

         NOTE: Use null in config for no default.
```

Edit the config file with a text editor or `nano ./myorg-tutorialassemblywf/nextflow.config` and add `use_skesa = false` in the `params` scope to fix this error. Boolean parameters can be set to `true` or `false` to define their default state, which can be overwritten by command line inputs. If a parameter requires a value, set a value (as shown here in `max_multiqc_email_size = '25.MB'`) or use `null` for an empty default input. The `fasta = null` line can also be removed because it is not needed.

```groovy
// Global default params, used in configs
params {

    // TODO nf-core: Specify pipeline command line flags
    // Input options
    input                      = null
    use_skesa                  = false

    // MultiQC options
    multiqc_config             = null
    multiqc_title              = null
    multiqc_logo               = null
    max_multiqc_email_size     = '25.MB'

    //...
}
```

Rerunning `nf-core pipelines schema lint ./myorg-tutorialassemblywf/nextflow_schema.json` should show that the error is fixed.

```
INFO     [PASS] Default parameters match schema validation
INFO     [PASS] Pipeline schema looks valid (found 26 params)
```

!!! warning "GitCommandError"
If the following `GitCommandError` appears, run `rm -rf ~/.config/nfcore/nf-core/modules` and reinstall the modules if necessary (fix found [here](https://nfcore.slack.com/archives/CE6SDBX2A/p1679053254975209)).

    ```text
    GitCommandError: Cmd('git') failed due to: exit code(1)
     cmdline: git checkout master
     stderr: 'error: Your local changes to the following files would be overwritten by checkout:
           tests/modules/nf-core/<some_module>/build
    Please, commit your changes or stash them before you can switch branches.
    Aborting'
    ```

### Running the base pipeline

The base pipeline can run FastQC and MultiQC by default.

```
nextflow run myorg-tutorialassemblywf/main.nf --input tutorial_samplesheet.csv --outdir tutorial_out -profile singularity
```

```
executor >  local (6)
[98/834fac] process > MYORG_TUTORIAL:TUTORIAL:INPUT_CHECK:SAMPLESHEET_CHECK (tutorial_samplesheet.csv) [100%] 1 of 1
[8b/8ad357] process > MYORG_TUTORIAL:TUTORIAL:FASTQC (SRR7693692_T1)                                   [100%] 3 of 3
[10/34cec0] process > MYORG_TUTORIAL:TUTORIAL:MULTIQC                                                  [100%] 1 of 1
-[myorg/tutorial] Pipeline completed successfully-
```

---

## Part 2: Add nf-core Modules

### Learning objectives

- Import nf-core modules into the pipeline
- Use if/else logic to have flexible control over the pipeline
- Understand the input/output of modules

??? note "Click here for helpful definitions"
**Directives**

    :   A programming construct that indicates to the coding language/interpreter how to process the input value that proceeds it. For example, the `label` directive in `label 'process_medium'` indicates to Nextflow that `'process_medium'` is a `label` object and should be treated as such. This has ties to the coding language concept of Object-Oriented Programming (OOP).

    **Tuple**

    :   A programming construct that acts as an ordered, immutable list. In a regular list, the order does not matter, which affects how the object is stored in memory. Tuples are ideal to use if the content and order of items needs to be static.

### Modules

!!! info "Module"
A `process` script that is self contained in order to be easily added or exchanged in any pipeline sometimes referred to as "atomic". An example of this would be a module file containing the process definition for a single tool such as `FastQC`.

- In most programming languages there is the concept of creating code blocks/modules that can be reused.

- Nextflow (DSL2) allows the definition of module scripts that can be included and shared across workflow pipelines.

- A module file is nothing more than a Nextflow script containing one or more process definitions that can be imported from another Nextflow script.

- A module can contain the definition of a function, process and workflow definitions.

The following example shows a basic Nextflow module template. Later examples cover these elements in more depth.

```groovy
process < name > {

  [ directives ]

  [ containers ]

  input:
    < process inputs >

  output:
    < process outputs >

  when:
    < condition >

  [script|shell|exec]:
    < user script to be executed >

}
```

### Importing nf-core modules

nf-core modules can be imported directly into a pipeline using `nf-core modules install <module name>`. Run the following commands to install QUAST and Shovill. The module scripts will be downloaded to the project's `/modules/nf-core` directory.

```
# Change into the pipeline/project directory
cd myorg-tutorial/

# Install nf-core modules
nf-core modules install shovill
nf-core modules install quast
```

The relevant Shovill output is shown below; the QUAST output is similar.

```
INFO     Installing 'shovill'
INFO     Use the following statement to include this module:

 include { SHOVILL } from '../modules/nf-core/shovill/main'
```

Add the include statement suggested by the output to the workflow. Edit `workflows/tutorial.nf` and add the following lines next to the similar include statements in the workflow script. The `as` keyword sets aliases for the Shovill processes.

```groovy
include { SHOVILL as SHOVILL_SPADES   } from '../modules/nf-core/shovill/main'
include { SHOVILL as SHOVILL_SKESA    } from '../modules/nf-core/shovill/main'
include { QUAST                       } from '../modules/nf-core/quast/main'
```

### nf-core style Module scripts

To understand the input/output requirements of the Shovill module, review the components of the module in closer detail. The module script is located in `modules/nf-core/shovill/main`.

- `tag` here is set to `meta.id`. A common queue Channel input in Nextflow is `[meta, data]`, which is an example of a tuple. For example `[[id: reads_1], 'reads_1.fastq']`, where the first brackets within the encompassing brackets refer to the `meta`, or the grouping of metadata that accompanies the data. This `id` typically comes from the samplesheet, and processes may also use it to name files. The `tag` directive tags the current iteration of the process so that it is easy to identify in a log file.

- `label` is useful for configuring processes. Configuration files can use the `withLabel` directive to manipulate resource allocation for any process with a particular label. More details are provided in the configuration section of this training.

- `conda` and `container` define the containers to use depending on which container management software the workflow configuration specifies. If Nextflow does not find these containers installed locally, it pulls them from their respective repositories. If a newer version is required, update these fields with the newest version information.

- `input:` and `output:` blocks define the data and data types that enter the datastream. The `emit:` statement at the end of the defined outputs refers to the object name that can be called in the workflow using the syntax `<process name>.out.<emit name>`. For instance, the contigs (see first output statement below) can be accessed in the main workflow with syntax such as `SHOVILL_SKESA.out.contigs`. **Understanding the data types here is key to configuring `Channel` inputs later on.**

- The `when:` block adds conditionals to the process, such as if/else logic. This line is primarily included to follow nf-core style format. This training does not cover this feature; see [Nextflow's documentation](https://www.nextflow.io/docs/latest/process.html) for more information.

- The `script:` block contains the commands/processes to be executed. This can be any program that the machine is able to recognize and run. Alternatives to the `script:` block include `exec:` and `shell:`, which interpret the block as Groovy and Bash scripts, respectively.

- At the end of the process, program versions are exported to `versions.yml`. This formatting is important for Nextflow's built-in version control and reporting.

```groovy
process SHOVILL {
    tag "$meta.id"
    label 'process_medium'

    conda "bioconda::shovill=1.1.0"
    container "${ workflow.containerEngine == 'singularity' && !task.ext.singularity_pull_docker_container ?
        'https://depot.galaxyproject.org/singularity/shovill:1.1.0--0' :
        'biocontainers/shovill:1.1.0--0' }"

    input:
    tuple val(meta), path(reads)

    output:
    tuple val(meta), path("contigs.fa")                         , emit: contigs
    tuple val(meta), path("shovill.corrections")                , emit: corrections
    tuple val(meta), path("shovill.log")                        , emit: log
    tuple val(meta), path("{skesa,spades,megahit,velvet}.fasta"), emit: raw_contigs
    tuple val(meta), path("contigs.{fastg,gfa,LastGraph}")      , optional:true, emit: gfa
    path "versions.yml"                                         , emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def memory = task.memory.toGiga()
    """
    shovill \\
        --R1 ${reads[0]} \\
        --R2 ${reads[1]} \\
        $args \\
        --cpus $task.cpus \\
        --ram $memory \\
        --outdir ./ \\
        --force

    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        shovill: \$(echo \$(shovill --version 2>&1) | sed 's/^.*shovill //')
    END_VERSIONS
    """
}
```

### Configuring the Shovill process

`process` blocks must be added to `conf/modules.config` so Nextflow copies the data correctly and configures the if/else logic used in the following steps. For example, the `SHOVILL_SPADES` block does the following:

1. Any process with the name `SHOVILL_SPADES` outputs its files from `work` to the `path:` directive's value.
2. The `mode:` directive defines the transfer method; this example uses `copy`.
3. The `pattern:` directive matches a pattern, or simply `contigs.fa` here as the files in which to copy.
4. The `saveAs:` directive renames the file.

```groovy
    withName: SHOVILL_SPADES {
        publishDir = [
            path: { "${params.outdir}/shovill" },
            mode: 'copy',
            pattern: "contigs.fa",
            saveAs: { "${meta.id}.spades.contigs.fa" }
        ]
    }

    withName: SHOVILL_SKESA {
        ext.args = '--assembler skesa'
        publishDir = [
            path: { "${params.outdir}/shovill" },
            mode: 'copy',
            pattern: "contigs.fa",
            saveAs: { "${meta.id}.skesa.contigs.fa" }
        ]
    }
```

### Adding Shovill to the pipeline

An earlier step imported Shovill into the pipeline under two aliases, `SHOVILL_SPADES` and `SHOVILL_SKESA`. Shovill is a genome assembler that optimizes the pre and post processing for other genome assemblers, including SPAdes, SKESA, Velvet, and Megahit. The pipeline should be able to switch between SPAdes and SKESA as the base assembler using the command line inputs defined previously. The following if/else logic uses those parameters to make that switch.

Shovill names all output files `contigs.fa`. For programs like QUAST that use the file name as a unique sample identifier, this behavior can cause issues. The output path can be redefined to the renamed/copied contigs from the previous step using the `map` operator. This uses the concepts of **closures** and the `it` variable from Nextflow I.

```groovy
    //
    // MODULE: SHOVILL
    //

    /*

    The following if/else logic states that if `--use_skesa` is provided as a command line parameter, then
    Shovill runs SKESA as its assembler. If otherwise not specified, Shovill runs SPAdes, i.e. the default.

    */

    if (params.use_skesa){
    SHOVILL_SKESA (
        ch_samplesheet // Older versions of nf-core reference "INPUT_CHECK.out.reads"
    )

    // Instantiate an empty queue channel
    ch_contigs = Channel.empty()
    // Append or "mix" the Shovill output to the queue channel and redefine the path value
    ch_contigs = ch_contigs.mix(SHOVILL_SKESA.out.contigs.map{ meta, it -> [ meta, file("${params.outdir}/shovill/${meta.id}.skesa.contigs.fa") ]})
    // Append or "mix" the Shovill output to the versions queue channel (created by nf-core create by default)
    ch_versions = ch_versions.mix(SHOVILL_SKESA.out.versions.first())

    } else {
    SHOVILL_SPADES (
        ch_samplesheet // Older versions of nf-core reference "INPUT_CHECK.out.reads"
    )

    ch_contigs = Channel.empty()
    ch_contigs = ch_contigs.mix(SHOVILL_SPADES.out.contigs.map{ meta, it -> [ meta, file("${params.outdir}/shovill/${meta.id}.spades.contigs.fa") ]})
    ch_versions = ch_versions.mix(SHOVILL_SPADES.out.versions.first())
    }
```

### Adding QUAST to the pipeline

The QUAST module's `main.nf` requires 3 inputs: an assembled genome, a reference genome, and a GFF file. The reference-based analysis steps that use the GFF or reference genome are not needed, so empty values (`[[],[]]`) are used to skip those steps.

```groovy
    //
    // MODULE: QUAST
    //

    /*

    QUAST accepts 3 tuples as input (meta, path)
        1. A fasta file of scaffolds/contigs
        2. A fasta reference for read mapping
        3. A GFF file for gene analysis

    Options 2 and 3 are not needed, so those channels are set as empty tuples "[[],[]]"

    */

    QUAST(
        ch_contigs,
        [[],[]],
        [[],[]]
    )

    ch_quast_multiqc=Channel.empty()
    ch_quast_multiqc= ch_quast_multiqc.mix(QUAST.out.results)
    ch_versions = ch_versions.mix(QUAST.out.versions.first())
```

### MultiQC

The `ch_quast_multiqc` Channel has already been created, so it only needs to be passed to MultiQC. Since MultiQC only needs paths as input, the `meta` part of the Channel can be omitted by calling the second item, i.e. the path to the QUAST reports, with `{it[1]}` (note that Groovy is 0-indexed). Add this under the similar lines found under the MultiQC process in the workflow script.

```groovy
    // Add QUAST results
    ch_multiqc_files = ch_multiqc_files.mix(ch_quast_multiqc.collect(){it[1]}.ifEmpty([]))
```

---

## Part 3: Add a Local Module and Run on HPC

### Learning objectives

- Add a custom module
- Run the pipeline
- Interpret results

### Custom module addition: Read counting

#### nf-core modules create

Existing code, commands, or scripts can be implemented as local Nextflow modules. This example converts a basic Bash read-counting command into a local module. Local modules are located in the project directory under `/modules/local/`. The `nf-core modules create` command generates a complete nf-core style module template with helpful instructions.

```
$ nf-core modules create

Name of tool/subtool: readcounter
WARNING  Could not find Conda dependency using the Anaconda API: 'readcounter'

Do you want to enter a different Bioconda package name? [y/n]: n

GitHub Username: (@author): @yourGitHubUsername

? Process resource label: process_single

Will the module require a meta map of sample information? [y/n] (y): y

INFO     Created / edited following files:
           ./modules/local/readcounter.nf
```

!!! warning
An error may occur when special characters are used in the module name. Ex. `WARNING  Tool/subtool name must be lower-case letters only, with no punctuation`

    SSL errors for the bio.tools ID step can be ignored because that step is not needed for the training.

#### READCOUNTER

The module contains a simple Bash command to count the total number of reads per sample. The generated nf-core style template includes more structure than required for this simple script and is used here mainly for demonstration. Modify the existing template or replace the entire script with the text from the code block below. The components of the module are as follows:

- The `tag` directive associates each process execution with a custom label, making it easier to identify in the log file or trace execution report

- The `label` directive is useful to organise workflow processes in separate groups which can be referenced in the configuration file to select and configure subset of processes having similar computing requirements

- The `shell` directive defines a custom shell command for process scripts. By default, script blocks are executed with /bin/bash -ue; this example adds extra options that are helpful for debugging

- The input/output blocks use the same pattern shown earlier; in this case, defining a script block with `script:` is not necessary given the use of the `shell` directive

- To output an environment variable from a process, use the `env` qualifier. More information regarding output qualifiers is available in [Nextflow's docs](https://www.nextflow.io/docs/latest/process.html#outputs)

```groovy
process READCOUNTER {
    tag "$meta.id"
    label 'process_single'
    shell '/bin/bash', '-euo', 'pipefail'

    input:
    tuple val(meta), path(reads)

    output:
    tuple val(meta), env(num_reads)

    """
    num_reads=\$(expr `zcat $reads | wc -l` / 4)
    """
}
```

!!! note
Since Nextflow uses `$` to expand variables defined in the Nextflow script, this syntax often conflicts with typical Bash implementations of `$`. This example avoids the conflict in two ways: first, by using the escape character `\` before the command substitution; second, by using a synonymous syntax with backticks instead of `$()`. The other workaround is to use the `shell:` block, which uses `!{variable}` for Nextflow variables instead of `$`. **The curly brackets after `!` are non-optional**

#### Adding READCOUNTER to the workflow

1. Add the `include` statement just like previously.

```groovy
include { READCOUNTER                 } from '../modules/local/readcounter'
```

2. The `view` Channel method prints the contents of the output stream from the process and maps the values to a string. **`view` is useful for debugging.**

```groovy
    //
    // MODULE: Read counter
    //
    ch_read_counter = ch_samplesheet // Older versions of nf-core reference "INPUT_CHECK.out.reads"

    READCOUNTER(
        ch_read_counter
    ).view{ meta, num_reads -> "There are $num_reads reads total in ${meta.id}" }
```

### Running the pipeline

!!! note
    Create and run this file from the proper directory (`cd ~/TRAINING/nextflow_pipeline_development_$(date +%m_%d_%Y)`). Avoid creating temporary files in the pipeline directory.

Set up a Bash script that can be executed either interactively or by submitting to the scheduler. Paste the following code into a file named `nf_tutorial.sh`. This example uses the `--use_skesa` parameter and an SGE scheduler; on SLURM, replace the `#$` directives with equivalent `#SBATCH` directives (see the [*Nextflow HPC Config File Usage Guide*](nextflow-config-usage-guide.md#hpc-job-script-example)).

```
#!/bin/bash
# qsub script for Nextflow Tutorial

# Purpose: Configure and submit a job using qsub on an SGE cluster.

# Load global profile settings
source /etc/profile  # Ensures access to environment variables and system-wide configurations.

# Job Configuration
# -----------------
# -o: Path to standard output file
# -e: Path to standard error file
# -N: Set job name
# -pe: Request parallel environment with specified slots
# -l h_rt: Set runtime limit
# -l h_vmem: Set virtual memory limit
# -q: Specify submission queue
# -cwd: Run script in current working directory
# -m & -M: Set email options

# Configuration Examples
#$ -o nextflow_tutorial.out
#$ -e nextflow_tutorial.err
#$ -N nextflow_tutorial
#$ -pe smp 4
#$ -l h_rt=72:00:00
#$ -l h_vmem=32G
#$ -q <queue>
#$ -cwd

# Load pinned Nextflow (or: conda activate nf-advanced)
module load nextflow/25.10.4

# Run pipeline
nextflow run myorg-tutorial/main.nf \
    -profile <institution>,singularity \
    --input tutorial_samplesheet.csv \
    --outdir nextflow_tutorial \
    --use_skesa \
    -resume
```

!!! note
The `-cwd` parameter for `qsub` uses the directory in which the qsub script is called as the working directory. Run `qsub` from `nextflow_training` for the above script to work as intended.

#### Final steps

Before executing the script directly, change the file permissions to allow execution.

```
chmod 755 nf_tutorial.sh
```

Execute the script.

```
./nf_tutorial.sh
```

!!! note
Perform the command `qsub ./nf_tutorial.sh` (or `sbatch ./nf_tutorial.sh` on SLURM) to submit the job to the cluster.

### Results

Any file outputs from processes will automatically generate subdirectories for that process in the designated `--outdir`

```
nextflow_tutorial/
├── fastqc
├── multiqc
│   ├── multiqc_data
│   └── multiqc_plots
│       ├── pdf
│       ├── png
│       └── svg
├── pipeline_info
├── quast
│   ├── sample1
│   │   ├── basic_stats
│   │   └── icarus_viewers
│   └── sample2
│       ├── basic_stats
│       └── icarus_viewers
└── shovill
```

The MultiQC report contains QUAST and FastQC results. Shovill can also be compared with different base assemblers or external datasets. QUAST reports that the L50 and Length (Mbp) are both 0.0. This result may appear unexpected because these are amplicon sequences from smaller genomic fragments. Therefore, there are so few base pairs that the total length rounds down to 0.0 Mega (one-million) base pairs. The N50 is the largest contig for each sample, so the L50 is 0.

!!! tip
The "Software Versions" section in the MultiQC report lists the versions of each tool.

### Data hygiene after completing a report, analysis, manuscript

!!! tip
Clean up work directories using `nextflow clean -f` or `rm -rf work`.

After the current dataset has been analyzed and the report, figure, or manuscript has been produced, intermediate output files should also be deleted (**Rule of thumb**: if a file can be regenerated in less than 24 hrs, delete it) and important input or output files that should be kept should be `gzip`-compressed. It is **not** necessary to keep all outputs indefinitely.

![Delete, Compress, Regenerate!](images/DCR_thumbnail.png){ style="display: block; margin: 0 auto;" }

---

## Workshop recap

Upon completion, participants have:

- Staged a training workspace and created a paired-end FASTQ samplesheet
- Initialized an nf-core style pipeline template with FastQC, MultiQC, nf-schema, and nf-core components
- Used `nf-core schema` tools to manage and validate pipeline parameters
- Added and configured the `use_skesa` parameter
- Ran the base pipeline to confirm FastQC and MultiQC execution
- Imported reusable Shovill and QUAST modules from nf-core
- Implemented if/else logic to switch between assembly options
- Practiced Channel formatting and manipulation to connect Shovill, QUAST, and MultiQC
- Added a custom local module
- Executed the pipeline on HPC
- Used `label` directives and configuration settings to control process behavior
- Reviewed cleanup and data hygiene practices for completed analyses

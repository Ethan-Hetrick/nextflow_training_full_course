# Writing Bioinformatics Workflows in Nextflow

This course teaches the Nextflow language by building an end-to-end read-mapping pipeline that follows nf-core conventions. It connects core syntax and dataflow concepts to process modules, subworkflows, schemas, institutional configuration, and a runnable pipeline implementation. Familiarity with shell commands, HPC concepts, basic programming, and Nextflow operations is helpful.

**Topics covered:**

- Nextflow and Groovy syntax
- Data types, conditional statements, operators, regular expressions (regex), and closures
- Dataflow channels, channel factories, and channel operators
- Process modules, directives, input/output (I/O), scripts, and stubs
- Workflows and subworkflows
- HPC best practices, execution, and process configuration
- nf-core module and pipeline-template structure
- nf-core command-line interface (CLI) tools and schema-driven pipeline setup
- Pipeline parameters, samplesheets, and institutional configuration
- Module installation and configuration
- Subworkflow and top-level workflow implementation, including empty-file handling and MultiQC integration
- Pipeline linting, testing, execution, reporting, and cleanup
- Development best practices and a note on artificial intelligence (AI)-assisted development

Participants focused on running and troubleshooting existing pipelines on HPC can use [*Running Nextflow Pipelines on HPC*](running-nextflow-pipelines-on-hpc.md).

## Nextflow Overview

> *"Nextflow is a workflow system for creating scalable, portable, and reproducible workflows. It uses a dataflow programming model that simplifies writing parallel and distributed pipelines by allowing you to focus on data flow and computation. Nextflow can deploy workflows on a variety of execution platforms, including your local machine, HPC schedulers, and cloud. Additionally, Nextflow supports a range of compute environments, software container runtimes, and package managers, allowing workflows to be executed in reproducible and isolated environments."* - *Nextflow Docs*

## Basic Syntax

Nextflow is implemented in [**Groovy**](# "A programming language in the Java ecosystem"). Its [**domain-specific language (DSL)**](# "A language specialized for a particular problem domain") exposes only a subset of Groovy, so the DSL relies on a small set of syntax patterns.

### Strict Syntax

!!! warning "New in Nextflow 26"
    Nextflow 26 uses the v2 syntax parser and enforces [**strict syntax**](https://docs.seqera.io/nextflow/strict-syntax "Syntax rules enforced by the v2 parser") by default. Pipelines written for earlier releases may require migration. Strict syntax limits unsupported Groovy patterns, while optional [**static typing**](https://docs.seqera.io/nextflow/tutorials/static-types "Type declarations checked before execution") enables earlier validation and clearer error reporting.

    New development should target v2. All examples in this training are written for the v2 parser and comply with strict syntax. For legacy compatibility, migration guidance, and supporting resources, see [*Navigating Strict Syntax in Nextflow 26*](navigating-strict-syntax-nextflow-26.md).

### Comments

[**Comments**](# "Text in source code that is ignored during execution") document code and come in two forms: [**line comments**](# "Comments that end at the end of a line") and [**block comments**](# "Comments that can span multiple lines").

```groovy
// Line comment example

/*

    Block comment example

*/
```

### Variables

[**Variables**](# "Named references to stored values") are declared with the `def` keyword. Access a variable by its name, or prefix it with `$` for [**string expansion**](# "Substitution of a variable value into text") inside a double-quoted string.

```groovy
// Define single variable
def x = 42

// Print variable
println x
println "The value of x is: $x"
```

!!! note
    `println` prints values to the standard output stream in Nextflow/Groovy, like `echo` in Bash.

`def` is also used to declare [**functions**](# "Named reusable blocks of code"), although typical Nextflow development rarely requires custom functions.

```groovy
def add(a, b) {
    a + b
}

println "2 + 2 = ${add(2, 2)}"
```

!!! warning "Syntax Convention"
    Use four spaces for each indentation level. Do not use tabs.

!!! warning "Syntax Convention"
    [**Curly braces**](# "Braces that enclose a code block: { }") `{ }` enclose code blocks and closures. [**Parentheses**](# "Marks that enclose conditions or call arguments: ( )") `( )` enclose conditions and [**arguments**](# "Values supplied when calling a process, workflow, function, or operator").

!!! warning "Syntax Convention"
    Use [**camelCase**](# "Words joined without spaces, with each word after the first capitalized") for functions. Do not use spaces, hyphens, or punctuation other than underscores in [**identifiers**](# "Names assigned to code elements such as variables or functions").

!!! warning "Activity"
    Test small code blocks as scripts before integrating them into a workflow. Workflows use a different structure and execution model.

    1. Create a script file (e.g. `add.nf`)
    2. Use `#!/usr/bin/env nextflow` as the shebang line
    3. Paste the above `add()` function. Make the file executable with `chmod +x add.nf`
    4. Execute with `./add.nf`

    The result should be `2 + 2 = 4`.

### Data Types

Variables can store several data types supported by Nextflow. These types commonly occur in Nextflow workflows.

#### Numbers

Nextflow supports [**integers**](# "Whole numbers without a decimal part"), [**floating-point values**](# "Numbers represented with a fractional or exponential part"), negative values, [**scientific notation**](# "Numbers expressed with a power-of-ten exponent"), and [**hexadecimal notation**](# "Base-16 representation of a number"). Numbers are commonly used for calculations, list indexes, and counts.

```text
// integer
42
-1
0b1001  // -> 9
031     // -> 25
0xabcd  // -> 43981

// real
3.14
-0.1
1.59e7  // -> 15_900_000
1.59e-7 // -> 0.000000159
```

#### Boolean

[**Booleans**](# "Logical values that are either true or false") use the lowercase literals `true` and `false`.

```groovy
def run_preprocessing   = true
def save_failed_qc      = false
```

!!! warning "Syntax Convention"
    Use [**snake_case**](# "Lowercase words separated by underscores") for variables and parameters.

#### String

[**Strings**](# "Sequences of characters used as text") can be contained in either single `'` or double `"` quotes.

```groovy
println "I said 'hello'"
println 'I said "hello" again!'
```

!!! warning "Syntax Convention"
    Use single quotes for literal text. Use double quotes when Nextflow must replace `$variable` or `${expression}` with a value.

#### Null

Use the [**null literal**](# "A value representing the absence of a value") when a variable is intentionally empty.

```groovy
def empty = null
```

#### Tuples and Lists

When multiple elements must be stored together, Nextflow commonly uses a [**tuple**](# "An ordered collection of values"). Each element has a stable position. A [**list**](# "An ordered collection that can be modified") is a similar general-purpose collection.

```groovy
def reads = tuple("R1.fastq", "R2.fastq")

// Access read 1
println reads[0]
```

!!! warning "Syntax Convention"
    [**Square brackets**](# "Brackets that enclose or access a collection: [ ]") `[ ]` access collection elements. They also create lists and maps and represent tuple-shaped channel values.

!!! note
    Nextflow is [**zero-indexed**](# "The first collection element has index 0"), meaning the first element of a collection is at position 0 rather than 1. For comparison, R is 1-indexed.

Lists are ordered, mutable collections. Tuples are generally preferred for structured channel values because each element has a defined position.

```groovy
// Regular list (not tuple)
def myList = [1776, -1, 33, 99, 0, 928734928763]

// Print first element in list
println myList[0]

// Common way to append to a list
myList << 3.14
```

!!! warning "Syntax Convention"
    Nextflow 26.04 supports [**records**](https://docs.seqera.io/nextflow/tutorials/static-types "Composite values whose fields are accessed by name") as a named-field alternative to positional tuples. Static typing is optional, and the tuple syntax used in this training remains supported.

#### Maps

[**Maps**](# "Collections that associate keys with values") use [**key-value pairs**](# "Named keys associated with corresponding values"), with `:` separating each key from its value. In Nextflow, maps commonly store [**sample metadata**](# "Descriptive attributes associated with a biological sample"):

```groovy
// Define sample metadata
def meta = [id: "sampleA", fastq_1: "/path/to/read/R1.fastq", fastq_2: "/path/to/read/R2.fastq"]

// Print
println meta.id
```

### Conditional Statements

[**Conditional statements**](# "Statements that select actions based on a condition"), such as `if/else`, control pipeline flow. The `when` conditional was previously supported but is now deprecated.

```groovy
def grade = true

// Statements in parentheses evaluate whether the statement is true or false
if( grade >= 90 )
    println 'You get an A!'
else if( grade >= 80 )
    println 'You get a B!'
else if( grade >= 70 )
    println 'You get a C!'
else if( grade >= 60 )
    println 'You get a D!'
else
    println 'You failed.'
```

!!! warning "Quiz"
    What would the result of the above conditional statement be?

### Operators

Nextflow uses [**operators**](# "Symbols that compare, combine, or transform values") for comparison, logic, membership, and arithmetic.

```groovy
// Value comparison
assert 2 + 2 == 4                 // Values are equal
assert 1 + 2 != 4                 // Values are not equal
assert 3 < 3.14                   // numbers are compared as numbers
assert 'hello' < 'world'          // strings are compared alphabetically

// Logic
assert (true && false) == false   // logical AND
assert (true || false) == true    // logical OR
assert (!true) == false           // logical NOT

// Membership
assert 2 in [1, 2, 3]             // item appears in list

// Arithmetic
assert 2 + 2 == 4
assert 2 * 3 == 6
assert 2 ** 8 == 256              // exponent
assert 7 % 2 == 1                 // modulo (division remainder)
```

!!! note
    An [**assertion**](# "A check that fails when an expected condition is false"), written with `assert`, raises an error if its condition is not satisfied. Assertions are frequently used in [**nf-test**](https://www.nf-test.com/ "A testing framework for Nextflow pipelines") to validate process outputs.

!!! warning "Quiz"
    What would `assert (!true) == false` evaluate to?

### Regular Expressions

Use [**regex**](# "Patterns used to match or transform text") with `=~` to find a pattern anywhere in a string, and with `==~` to match a complete string:

```groovy
assert 'hello world' =~ /hello/
assert 'hello' ==~ /hello/

assert 'colour'.replaceFirst(/ou/, 'o') == 'color'
assert 'cheesecheese'.replaceAll(/cheese/, 'nice') == 'nicenice'
```

!!! note
    Regex is useful for [**channel branching**](# "Routing channel values according to conditions").

### Closures

A [**closure**](# "An anonymous reusable block of code that can accept arguments") consists of a parameter list and a body enclosed in curly braces:

```groovy
def square = { v -> v * v }
assert square.call(9) == 81
```

!!! note
    Closures are frequently used to manipulate channels.

## Dataflow Channels

A [**dataflow channel**](# "An asynchronous data stream connecting processes and operators"), or simply *channel*, carries values between [**processes**](# "Reusable definitions of computational tasks") asynchronously rather than strictly sequentially. A [**task**](# "A single execution of a process") is one execution of a process.

!!! note "Example"
    Consider two samples that proceed through a two-step workflow. Sample A finishes process 1 before Sample B. If the processes are connected by a channel, Sample A can proceed to process 2 before Sample B finishes process 1. This dataflow model enables parallel execution.

Nextflow provides built-in functions for channel creation and manipulation. [**Channel factories**](https://docs.seqera.io/nextflow/workflow#factories "Functions that create channels") create channels, while [**channel operators**](https://docs.seqera.io/nextflow/workflow#operators "Functions that transform or combine channels") transform or combine them. A common pattern is to create an empty channel and mix process outputs into it.

```groovy
// Create empty channel with the empty() Channel Factory
ch_processed_reads = channel.empty()

// Add processed reads to the channel using the mix() channel operator
ch_processed_reads = ch_processed_reads.mix(FASTP.out.reads)                            // channel: [meta, [read_1, read_2]]
//                                                                                                            ^      ^
//                                                                                                            |      |
//                                                                                                     (Reads are in a tuple)

// Convert [meta, [read_1, read_2]] -> [meta, read_1, read_2]
ch_processed_reads = ch_processed_reads.map{meta, reads -> [meta, reads[0], reads[1]] } // channel: [meta, read_1, read_2]
//                                                                                                           ^       ^
//                                                                                                           |       |
//                                                                                                     (Reads are separated)
```

!!! tip "Best Practice"
    Use one blank line between logical groups. Keep each call beside its related channel assignments, and align related declarations horizontally only when the alignment improves readability.

!!! warning "Syntax Convention"
    Use lowercase `channel` rather than `Channel`. Channel names use lowercase `snake_case`; nf-core commonly prefixes channels containing structured values with `ch_`. See [*Strict Syntax*](https://docs.seqera.io/nextflow/strict-syntax#channel-vs-channel).

### Optional Inputs

Nextflow has no native optional input syntax. nf-core components pass an [**empty list**](# "A list containing no values") (`[]`) to indicate that an optional input is not provided. In the mapping example, `[]` indicates that the optional FASTA index is not provided. This placeholder differs from `channel.empty()`, which creates a channel that emits no values.

## Process Modules

Nextflow supports [**process modules**](# "Reusable process definitions stored in separate files"). A script loads a module with the [**include directive**](# "A statement that imports a process or workflow"), similar to Python's `import`. This modular design improves maintainability and readability.

!!! tip "Best Practice"
    Process module logic should be contained in a single `main.nf` script with only one defined process.

### Module File Structure

Below is the module file structure specified by nf-core. Each module has a subdirectory under `nf-core` or `local`, depending on its source. A module directory typically contains metadata, environment configuration, [**continuous integration (CI) tests**](# "Automated tests run when code changes"), and the main process script.

```text
myorg-readmap/
`-- modules
    |-- local       # custom module location
    `-- nf-core     # nf-core module location
        `-- fastqc  # each module gets a subdirectory
            |-- environment.yml        # conda environment configuration
            |-- main.nf                # module script
            |-- meta.yml               # module metadata
            `-- tests                  # nf-test directory
                |-- main.nf.test       # nf-test script
                `-- main.nf.test.snap  # nf-test snapshot
```

!!! tip "Best Practice"
    Do not edit installed nf-core modules directly. Use nf-core's patch workflow, or maintain customized code under `modules/local`.

### Process Module Syntax

An nf-core process module defines one process in a `main.nf` file. A process typically contains [**directives**](# "Settings that control process execution"), [**I/O declarations**](# "Channel values accepted and emitted by a process"), a [**`script:` block**](# "Commands executed by a process"), and an optional [**`stub:` block**](# "Lightweight commands used for a stub run"). The `SAMTOOLS_COVERAGE` example demonstrates this structure.

#### 1. Declare the Process

Begin the module with the `process` keyword and process name:

```groovy
process SAMTOOLS_COVERAGE {
    ...
}
```

!!! warning "Syntax Convention"
    nf-core process names use [**SCREAMING_SNAKE_CASE**](# "Uppercase words separated by underscores"), such as `SAMTOOLS_COVERAGE`.

#### 2. Add Directives and Software

Add directives inside the process definition. Directives configure task labels, computational resources, and software dependencies.

- The [**`tag` directive**](# "A custom task label shown in execution logs") identifies a task in execution logs. Here, the tag is the sample ID stored in `meta.id`.
- A [**process label**](# "An annotation used to apply configuration to a process") applies resource settings defined in configuration files such as `conf/base.config`.
- `conda` and `container` define software dependencies. nf-core modules provide [**Conda environments**](# "Defined collections of installed software packages") and [**software containers**](# "Isolated packages containing software and its dependencies") for Docker and Singularity.

```groovy
    tag "${meta.id}"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/e9/e994bf4eb3731150511a14f5706b7bdfd64df1b6d40898fff334286c027e0859/data'
        : 'community.wave.seqera.io/library/htslib_samtools:1.24--d697cfb9dce007cd'}"
```

#### 3. Declare Inputs and Outputs

Add the `input:` and `output:` blocks to define the process I/O channels:

```groovy
    input:
    tuple val(meta), path(input), path(input_index)
    tuple val(meta2), path(fasta), path(fai)

    output:
    tuple val(meta), path("*.txt"), emit: coverage
    tuple val("${task.process}"), val('samtools'), eval("samtools version | sed '1!d;s/.* //'"), topic: versions, emit: versions_samtools
```

[**Qualifiers**](# "Declarations of how process values are handled") specify how values are interpreted:

- [**`val`**](# "Accepts a value without staging a file") assigns a channel value to a variable.
- [**`path`**](# "Stages a file in the task directory") makes a file available in the process [**work directory**](https://docs.seqera.io/nextflow/cache-and-resume#work-directory "The isolated directory where a task executes"). Output paths may use a [**glob**](https://docs.oracle.com/javase/tutorial/essential/io/fileOps.html#glob "A wildcard pattern used to match file paths").
- [**`tuple`**](# "Groups multiple values into one channel item") groups multiple values into one channel item.
- [**`eval`**](# "Captures standard output from a command") captures output from a command.
- [**`emit`**](# "Assigns a name to an output channel") names an output channel.
- [**`topic`**](# "Sends a value to a topic channel") sends a value to a topic channel.

!!! warning "Syntax Convention"
    Typed processes declare inputs and outputs with types such as `Path` and can use records for composite values. Static typing is optional; the `val`, `path`, and `tuple` qualifiers shown here remain supported for untyped processes.

#### 4. Add Execution Blocks

The remaining blocks control whether the process runs and which commands it executes.

##### 4A. Add Conditional Execution

Add the configurable `when:` placeholder to apply an optional execution condition:

```groovy
    when:
    task.ext.when == null || task.ext.when
```

!!! warning "Legacy `when:` block"
    The condition has no effect unless `task.ext.when` is defined. Strict syntax discourages process-level `when:` blocks.

##### 4B. Add the Script Block

[**Process extension variables**](# "Configuration values used to customize a process") such as `task.ext.args` and `task.ext.prefix` customize module behavior without editing the process. [**Path objects**](# "Objects representing filesystem paths") provide properties such as `input.name`.

Add the `script:` block containing the commands executed by a normal task:

```groovy
    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def reference = fasta ? "--reference ${fasta}" : ""

    if (input.name.endsWith('.cram') && (!fasta || !fai)) {
        error("CRAM input file provided but no reference FASTA and/or FAI index for said reference, both are required for CRAM input.")
    }
    """
    samtools \\
        coverage \\
        ${args} \\
        -o ${prefix}.txt \\
        ${reference} \\
        ${input}
    """
```

Inside a double-quoted Nextflow script string, prefix `$` with `\` when Bash rather than Nextflow should expand the value.

!!! warning "Quiz"
    Why is `\\` correct rather than `\` in the process script?

##### 4C. Add the Stub Block

Add the optional `stub:` block to create representative output for `-stub-run` without executing SAMtools:

```groovy
    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    echo "#rname\tstartpos\tendpos\tnumreads\tcovbases\tcoverage\tmeandepth\tmeanbaseq\tmeanmapq" > ${prefix}.txt
    echo "chr21\t16570000\t16610000\t8741\t39996\t99.9875\t32.4854\t29.6\t59.8" >> ${prefix}.txt
    """
}
```

#### 5. Call the Module

Save the process definition, include the module in a workflow, and supply channels that match its declared inputs:

```groovy
include { SAMTOOLS_COVERAGE } from './modules/nf-core/samtools/coverage/main'

SAMTOOLS_COVERAGE (
    ch_input,      // channel: [ val(meta), path(input), path(input_index) ]
    ch_reference  // channel: [ val(meta2), path(fasta), path(fai) ]
)
```

## Workflows

A [**workflow**](# "A composition of processes and dataflow logic") composes processes and channel logic. A [**subworkflow**](# "A named reusable workflow component") is a named workflow kept as a reusable component; both use the same syntax.

A named workflow can be invoked by another workflow. An unnamed [**entry workflow**](# "The workflow invoked when a pipeline starts") is the pipeline entry point. Both use the `workflow` keyword, but only the named form includes an identifier.

```groovy
include { sayHello } from './modules/sayHello.nf'

// Named workflow
workflow MY_WORKFLOW {
    sayHello()
}

// Entry workflow
workflow {
    MY_WORKFLOW()
}
```

!!! warning "Syntax Convention"
    nf-core named workflows and subworkflows use SCREAMING_SNAKE_CASE. Entry workflows remain unnamed. Named workflow sections follow `take:`, `main:`, and `emit:` in that order.

!!! warning "Syntax Convention"
    Typed workflows add type annotations to `take:` inputs and may annotate `emit:` outputs. They assign process and workflow return values instead of accessing outputs through `.out`. Static typing is optional, and the untyped `.out` syntax used in this workshop remains supported.

## Configuration

Nextflow separates pipeline logic from [**execution configuration**](# "Settings that control how and where a pipeline runs"), allowing the same analysis code to run in different environments. This makes a pipeline [**portable**](# "Able to run across different computing environments") and [**reproducible**](# "Able to produce consistent results from the same inputs and settings"). Nextflow configuration files are commonly used to:

- run a pipeline with an [**executor**](# "The computing backend that runs pipeline tasks") such as a local computer, cluster, or cloud platform
- configure [**pipeline parameters**](# "Runtime inputs that control pipeline behavior")
- manage process resource allocations using labels
- customize process module behavior (e.g. resource allocation, CLI flags)
- specify test data for an [**integration test**](# "A test that verifies multiple pipeline components together")
- group settings into a [**configuration profile**](# "A named set of Nextflow configuration settings")
- set defaults for Nextflow runtime options

See [Nextflow's documentation](https://docs.seqera.io/nextflow/config) for an exhaustive list of use cases.

For institutional profiles, process labels, and HPC submission guidance, see the [*Nextflow HPC Config File Usage Guide*](nextflow-config-usage-guide.md).

!!! warning "Walkthrough"
    Review these configuration examples from popular Nextflow pipelines:

    - Pipeline parameters and runtime defaults: [`nextflow.config`](https://github.com/nf-core/rnaseq/blob/3.26.0/nextflow.config)
    - Generic process resource labels: [`conf/base.config`](https://github.com/nf-core/rnaseq/blob/3.26.0/conf/base.config)
    - Process module configuration: [`conf/modules/<module>.config`](https://github.com/nf-core/rnaseq/blob/3.26.0/conf/modules/align_hisat2.config)

!!! tip "Best Practice"
    The module configuration convention has shifted from a single `conf/modules.config` file to modular configuration files grouped by module or module category and stored individually under `conf/modules/<module>.config`.

## nf-core Pipeline Template

Nextflow pipeline codebases can be complex to manage. The [**nf-core pipeline template**](# "A standardized starter project for an nf-core pipeline") provides a customizable structure that integrates with the [**nf-core CLI**](# "A text-based interface operated with terminal commands").

The basic nf-core pipeline template separates pipeline logic, reusable components, configuration, documentation, and tests. Hover over any path for a short description.

The template uses a [**samplesheet**](# "A table describing samples and their input files") for sample input and [**schemas**](# "Machine-readable definitions of structure and validation rules") to validate inputs and parameters.

- [`<pipeline>/`](# "Root directory of the nf-core pipeline")
  - [`assets/`](# "Pipeline assets, templates, and example input files")
    - [`assets/samplesheet.csv`](# "Example samplesheet for pipeline input")
    - [`assets/schema_input.json`](# "Schema describing the samplesheet columns")
  - [`conf/`](# "Default pipeline and test configuration files")
    - [`conf/base.config`](# "Default process resource labels and retry behavior")
    - [`conf/modules/`](# "Configuration files grouped by module or module category")
      - [`conf/modules/<module>.config`](# "Module-specific arguments and output publishing configuration")
    - [`conf/test.config`](# "Configuration and input data for the minimal test profile")
    - [`conf/test_full.config`](# "Configuration and input data for a full-sized test run")
  - [`docs/`](# "Pipeline usage, output, and contribution documentation")
    - [`docs/CONTRIBUTING.md`](# "Guidance for contributing to the pipeline")
    - [`docs/output.md`](# "Descriptions of pipeline output files")
    - [`docs/README.md`](# "Index of the pipeline documentation")
    - [`docs/usage.md`](# "Instructions and parameters for running the pipeline")
  - [`modules/`](# "Nextflow processes that run individual tools")
    - [`modules/nf-core/<tool>/`](# "Reusable tool module installed from nf-core/modules")
      - [`modules/nf-core/<tool>/main.nf`](# "Nextflow process definition for the tool")
      - [`modules/nf-core/<tool>/meta.yml`](# "Module metadata and input-output documentation")
      - [`modules/nf-core/<tool>/tests/`](# "nf-test files for the module")
        - [`modules/nf-core/<tool>/tests/main.nf.test`](# "nf-test definition for the module process")
        - [`modules/nf-core/<tool>/tests/main.nf.test.snap`](# "Generated reference snapshot for module outputs")
    - [`modules/local/<tool>/`](# "Pipeline-specific tool module maintained locally")
  - [`subworkflows/`](# "Reusable workflows that combine modules or utility logic")
    - [`subworkflows/nf-core/<subworkflow>/`](# "Reusable subworkflow installed from nf-core/modules")
      - [`subworkflows/nf-core/<subworkflow>/main.nf`](# "Nextflow workflow or function definitions")
      - [`subworkflows/nf-core/<subworkflow>/meta.yml`](# "Subworkflow metadata and input-output documentation")
      - [`subworkflows/nf-core/<subworkflow>/tests/`](# "nf-test files for the subworkflow")
        - [`subworkflows/nf-core/<subworkflow>/tests/main.nf.test`](# "nf-test definition for the subworkflow")
        - [`subworkflows/nf-core/<subworkflow>/tests/main.nf.test.snap`](# "Generated reference snapshot for subworkflow outputs")
    - [`subworkflows/local/`](# "Pipeline-specific subworkflows maintained locally")
  - [`tests/`](# "Pipeline-level nf-test tests and test configuration")
    - [`tests/default.nf.test`](# "Default end-to-end pipeline test")
    - [`tests/default.nf.test.snap`](# "Generated reference snapshot for pipeline outputs")
    - [`tests/nextflow.config`](# "Nextflow configuration used by pipeline tests")
  - [`workflows/`](# "Pipeline analysis workflows")
    - [`workflows/<pipeline>.nf`](# "Central analysis workflow called by the entrypoint")
  - [`CHANGELOG.md`](# "Record of notable changes by pipeline release")
  - [`CITATIONS.md`](# "References for the pipeline and its software")
  - [`CODE_OF_CONDUCT.md`](# "Community standards for contributors")
  - [`LICENSE`](# "Terms under which the pipeline is distributed")
  - [`main.nf`](# "Nextflow entrypoint that initializes, runs, and completes the pipeline")
  - [`modules.json`](# "Manifest of installed modules and subworkflows")
  - [`nextflow.config`](# "Main Nextflow configuration and profile definitions")
  - [`nextflow_schema.json`](# "Schema for pipeline parameters and validation")
  - [`nf-test.config`](# "Configuration for the nf-test test framework")
  - [`README.md`](# "Pipeline overview and quick-start documentation")
  - [`ro-crate-metadata.json`](# "Workflow metadata in RO-Crate format")
  - [`tower.yml`](# "Launch configuration for Seqera Platform")

# Pipeline Workshop

## 1: Set Up the Pipeline

1. Connect to your HPC cluster using [**Secure Shell (SSH)**](# "A protocol for secure remote shell access") or another supported method:

```bash
# From terminal
ssh <username>@<hpc_login_node>
```

!!! danger "Warning"
    A [**high-performance computing (HPC) cluster**](# "A shared system that schedules work across compute nodes") with Singularity/Apptainer is assumed for examples. The pipeline can also be developed on a Linux workstation; omit the scheduler commands and `hpc` profile in that case.

2. Start an [**interactive session**](# "A scheduled shell session on a compute node"):

```bash
# SLURM
srun --pty bash

# SGE
qlogin
```

3. Install these pinned versions.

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

!!! danger "Warning"
    This training was created and tested with Nextflow v26.04.4 and nf-core tools 4.0.2. Using different versions may prevent the examples from working as intended.

### 1A: Define the Pipeline Data Flow

![Read preprocessing and mapping workflow schematic](images/nextflow/workflow_diagram.png)

Every pipeline project should begin with a simple [**workflow schematic**](# "A diagram outlining a pipeline's main functionality and steps") before implementation. See [nf-core workflow schematic examples](https://nf-co.re/docs/community/brand/workflow-schematics#examples).

### 1B: Create a Pipeline Template

```bash
# Activate pinned nf-core tools (or: module load nf-core/4.0.2)
source ~/venvs/nf-core/bin/activate

# Launch nf-core create interface
nf-core pipelines create
```

!!! tip "Best Practice"
    Always specify the software version to keep workflows reproducible, as the default version changes with updates.

**Customize the template.** The nf-core pipeline template is fully customizable, allowing selection of only the required features.

1. Click ![Let's go button](images/nextflow/lets-go-button.png) and ![Custom button](images/nextflow/custom-button.png).
2. Fill out all four entries. The values do not matter as long as no field is blank and the workflow name contains no special characters. For example:

   - **GitHub organisation:** `myorg`
   - **Workflow name:** `readmap`
   - **Pipeline description:** `Basic read mapping pipeline`
   - **Name of author:** `yourName`

    !!! danger "Warning"
        Workflow names should not contain capital letters, special characters, or numbers.

    !!! note
        A GitHub handle is also commonly used for the author name.

   Click ![Next button](images/nextflow/next-button.png).

3. Toggle off "Use reference genomes" and "Add configuration files" and click ![Continue button](images/nextflow/continue-button.png).

![Disable reference genomes and configuration files](images/nextflow/disable-template-options.png)

4. Click ![Finish button](images/nextflow/finish-button.png), ![Continue button](images/nextflow/continue-button.png), ![Finish without creating a Git repository button](images/nextflow/finish-wo-git-repo-button.png), and ![Close button](images/nextflow/close-button.png).

!!! note "nf-core tools configuration"
    Inspect `.nf-core.yml` in the pipeline root. This file identifies the repository type and stores pipeline metadata used by nf-core tools, including lint exceptions, skipped template features, and component update settings.

If using nf-core 4.0.2, update the [**nf-schema plugin**](# "A Nextflow plugin for parameter schema validation") version in `nextflow.config` to `'nf-schema@2.7.2'` before the first run to prevent parameter parsing warnings. [(See more information)](https://nf-co.re/blog/2026/parameter-types).

Test the template:

```bash
nextflow run myorg-readmap/ -profile test,singularity --outdir test_template
```

For subsequent testing, ensure that `testing/` is listed in `.gitignore`.
After each integration step, run the pipeline from within the project
directory and write its output to a distinct directory under `testing/`.

!!! danger "Change into the pipeline directory"
    Run `cd myorg-readmap/`. Otherwise, add `-d </path/to/pipeline>` to each nf-core command below.

### 1C: Configure Test Data and the Test Profile

The `test` profile uses public test data from [nf-core/test-datasets](https://github.com/nf-core/test-datasets/tree/viralrecon): four paired-end SARS-CoV-2 samples and the MN908947.3 reference genome. Nothing needs to be downloaded. Nextflow automatically stages remote files referenced by URL (e.g. `https://`) into the work directory when a task needs them.

Create a test samplesheet that points to the raw GitHub URLs of the FASTQ files:

```bash
base='https://raw.githubusercontent.com/nf-core/test-datasets/viralrecon/illumina/sispa'
{ printf '%s\n' 'sample,fastq_1,fastq_2' >&3; for id in SRR11140744 SRR11140746 SRR11140748 SRR11140750; do printf '%s,%s,%s\n' "$id" "${base}/${id}_R1.fastq.gz" "${base}/${id}_R2.fastq.gz" >&3; done; } 3>assets/samplesheet_test.csv
```

!!! note "Generate Clean CSV Files"
    Whenever possible, generate samplesheets with Linux command-line tools to
    avoid unexpected line endings or control characters. Here, `printf`
    produces consistently formatted CSV rows, while file descriptor 3 directs
    only the intended output to the file and prevents terminal-integration
    escape sequences from being captured.

Update `conf/test.config` as follows:

```groovy
/*

Test profiles should run within 5 minutes or less
using the lowest intended resource requirement

*/

process {
    resourceLimits = [
        cpus: 4,
        memory: '15.GB',
        time: '1.h'
    ]
}

params {
    config_profile_name        = 'Test profile'
    config_profile_description = 'Minimal test dataset to check pipeline function'

    // Input data
    input     = "${projectDir}/assets/samplesheet_test.csv"
    reference = 'https://raw.githubusercontent.com/nf-core/test-datasets/viralrecon/genome/MN908947.3/primer_schemes/artic/nCoV-2019/V1200/nCoV-2019.reference.fasta'
}
```

!!! note "Remote Test Data"
    `${projectDir}` resolves the samplesheet relative to the pipeline directory, so the profile works from any launch directory. Remote inputs require network access from the node that runs Nextflow; staged copies are cached in the work directory and reused with `-resume`.

Run the pipeline from the project directory:

```bash
nextflow run . \
    -profile test,singularity \
    --outdir testing/test_profile
```

### 1D: Configure Pipeline Parameters

**Launch the Schema Builder.** Use the interactive [**nf-core schema builder**](# "A graphical tool for editing an nf-core parameter schema") to configure the parameter schema:

1. Run `nf-core pipelines schema build`.
2. Type `y` and press `Enter` when asked to launch.
3. Click "Open" if a pop-up appears. Otherwise, press `Ctrl` while clicking the link, or paste the link into a browser.

!!! tip "Best Practice"
    Avoid managing `nextflow_schema.json` manually, as small human errors are easy to make.

**Add pipeline parameters.** Add `adapters` and `reference` under *Input options*:

1. Click ![Add parameter button](images/nextflow/add-param-button.png) to add each parameter and fill out the fields.
2. Configure the parameters as shown:

   ![Schema Builder parameter fields](images/nextflow/schema_builder_input.png)

3. Click ![Finished button](images/nextflow/finished-button.png).

**Add the [Quality Control (QC)](# "Checks used to assess input or result quality") parameter group.** Add a new group and the [**QC option**](# "A setting that controls checks of input or result quality") `skip_qc`:

1. Click ![Add group button](images/nextflow/add-group-button.png).
2. Set the group title to `QC options` and its description to `Options for quality control`.
3. Drag the group between *Input/output options* and *Generic options*.
4. Click ![Add parameter button](images/nextflow/add-param-button.png) within the new group and configure:

   - **ID:** `skip_qc`
   - **Description:** `Skip read QC`
   - **Type:** `boolean`
   - **Default:** `false`

5. Click ![Finished button](images/nextflow/finished-button.png).

!!! warning "Double Check"
    The CLI output should read `Writing schema with 22 params: 'nextflow_schema.json'`. If it does not say `22 params`, relaunch the schema builder.

**Lint the parameter schema.** nf-core provides utilities to [**lint**](# "Statically check files for errors and convention violations") Nextflow code. Run:

```bash
nf-core pipelines schema lint
```

Address the error `Not in pipeline parameters. Check nextflow.config` by appending default values for every added parameter to `nextflow.config` until the lint check passes.

The linter may recommend removing the schema default for `skip_qc` because it is `false`. Retain the value for this workshop so the schema matches the configured pipeline default.

### 1E: Add Institutional Configuration

Add your cluster's institutional configuration file from the public [nf-core/configs](https://github.com/nf-core/configs) repository to the pipeline project. Replace `<institution>` with the profile name for your cluster (see the [list of available configs](https://nf-co.re/configs)):

```bash
curl -fsSL -o conf/hpc.config \
    https://raw.githubusercontent.com/nf-core/configs/master/conf/<institution>.config
```

!!! tip "Best Practice"
    Because the upstream config changes regularly, copy it into the pipeline so it can be [**version controlled**](# "Tracked with a recorded history of file changes"). After updating the copy, run an integration test.

Register the copy as a profile inside the existing `profiles` block in `nextflow.config`:

```groovy
hpc {
    includeConfig 'conf/hpc.config'
}
```

`-c` is no longer required to load these configuration settings; select them with `-profile hpc`.

!!! note "No Config for Your Cluster?"
    If nf-core/configs has no profile for your system, create `conf/hpc.config` from the minimal site config in the usage guide, or ask your HPC administrators for one.

The [*Nextflow HPC Config File Usage Guide*](nextflow-config-usage-guide.md) is the canonical reference for the available profiles, queue labels, and production-use recommendations.

Synchronize parameters supplied by the institutional configuration with the schema:

```bash
nf-core pipelines schema build --no-prompts
```

### 1F: Samplesheet Schema Customization

The workshop uses `sample,fastq_1,fastq_2` as its samplesheet input format. Customizing this structure is outside the scope of this training. If a different format is required, see the [nf-schema samplesheet examples](https://nextflow-io.github.io/nf-schema/latest/samplesheets/examples/) for patterns that manipulate the channel produced by `samplesheetToList()` to fit process inputs.

### 1G: Create Local Subworkflows

The pipeline separates read preprocessing and mapping into reusable local subworkflows. Use nf-core tools to generate [**boilerplate**](# "Starter code intended for customization") for both subworkflows:

```bash
# When prompted for a GitHub username, type "@[username]"
nf-core subworkflows create preprocessing
nf-core subworkflows create mapping
```

!!! note "Routine updates"
    `nf-core subworkflows update <subworkflow>` updates a subworkflow installed from a remote repository. Use `nf-core subworkflows update --all` to update all installed subworkflows; locally created subworkflows remain under local project maintenance.

## 2: Pipeline Implementation

### 2A: Install nf-core Modules

`nf-core modules install [OPTIONS]` downloads the specified nf-core module source files and installs them into the pipeline template structure. These modules provide read quality assessment and trimming, reference indexing, read alignment, and alignment coverage assessment. Install them:

```bash
sha='e8c96d814d65d575a840063c90905e44ac5ecc12'

nf-core modules install minibwa/map -s "$sha"
nf-core modules install minibwa/index -s "$sha"
nf-core modules install fastp -s "$sha"
nf-core modules install samtools/coverage -s "$sha"
nf-core modules install samtools/faidx -s "$sha"
```

!!! note
    `-s`/`--sha` specifies a Git [**Secure Hash Algorithm (SHA) commit identifier**](# "A unique identifier for a recorded Git revision"). It keeps these examples consistent while nf-core modules receive frequent rolling updates.

!!! note "Routine updates"
    `nf-core modules update <module>` updates a module installed from a remote repository. The command checks the installed module metadata recorded in `modules.json` and updates that record with the selected module version. Use `nf-core modules update --all` to update all installed modules in the pipeline.

### 2B: Configure Modules

This configuration customizes `MINIBWA_MAP` without editing the installed module source. `ext.args2` passes the output-format option to the module's second command.

Add this process configuration to `conf/modules/minibwa.config`:

```groovy
process {
    withName: MINIBWA_MAP {
        ext.args2 = '--output-fmt cram'
    }
}
```

Add the configuration file to `nextflow.config`:

```groovy
includeConfig 'conf/modules/minibwa.config'
```

!!! tip "Best Practice"
    CRAM (Compressed Reference-Oriented Alignment Map) is up to 60% smaller than BAM files but requires the reference index to decompress. This dramatically reduces the storage burden of certain workflows.

### 2C: Implement the Preprocessing Subworkflow

The `PREPROCESSING` subworkflow evaluates raw read quality with FASTQC and trims and filters reads with fastp. The implementation includes both modules, declares the read and adapter inputs, prepares the FASTP input tuple, gathers QC reports for [**MultiQC**](# "A tool that combines reports from multiple bioinformatics tools"), documents channel structures, and emits the processed reads.

Add to `subworkflows/local/preprocessing/main.nf`:

```groovy
/*
    SUBWORKFLOW: Preprocessing
    DESCRIPTION: Performs quality assessment and preprocessing of Illumina short reads
*/

include { FASTP                  } from '../../../modules/nf-core/fastp/main'
include { FASTQC                 } from '../../../modules/nf-core/fastqc/main'

workflow PREPROCESSING {

    take:
    ch_reads // channel: [ val(meta), [ fastq_1, fastq_2 ] ]
    adapters // path to adapter FASTA, or an empty value

    main:
    def ch_multiqc_files = channel.empty()

    //
    // MODULE: Run FastQC
    //

    FASTQC(ch_reads)
    ch_multiqc_files = ch_multiqc_files.mix(FASTQC.out.zip.map{ _meta, file -> file })

    //
    // MODULE: fastP
    //

    /* FASTP input:

           tuple val(meta), path(reads), path(adapter_fasta)
           val   discard_trimmed_pass
           val   save_trimmed_fail
           val   save_merged
    */

    // Map existing reads channel to a new one, add adapter file to tuple
    ch_fastp_reads = ch_reads.map {
        meta, reads -> [ meta, reads, adapters ]
    }

    FASTP ( ch_fastp_reads, false, false, false )
    ch_multiqc_files = ch_multiqc_files.mix(FASTP.out.json.map{ _meta, file -> file })

    emit:
    reads        = FASTP.out.reads           // channel: [ val(meta), [ fastq_1, fastq_2 ] ]
    multiqc      = ch_multiqc_files
}
```

### 2D: Implement the Mapping Subworkflow

The `MAPPING` subworkflow builds the required FASTA and MiniBWA indexes, aligns reads with MiniBWA, and calculates alignment coverage with SAMtools. The implementation includes the four modules, declares the read and reference inputs, prepares module-specific tuples, documents channel structures, and emits the aligned reads and MultiQC inputs.

Add to `subworkflows/local/mapping/main.nf`:

```groovy
/*
    SUBWORKFLOW: Mapping
    DESCRIPTION: Performs read alignment and alignment quality assessment of Illumina short reads
*/

include { MINIBWA_MAP        } from '../../../modules/nf-core/minibwa/map/main'
include { MINIBWA_INDEX      } from '../../../modules/nf-core/minibwa/index/main'
include { SAMTOOLS_COVERAGE  } from '../../../modules/nf-core/samtools/coverage/main'
include { SAMTOOLS_FAIDX     } from '../../../modules/nf-core/samtools/faidx/main'

workflow MAPPING {

    take:
    ch_reads     // channel: [ val(meta), [ fastq_1, fastq_2 ] ]
    ch_reference // channel: file(params.reference)

    main:
    // NOTE: getSimpleName() gets the path name without any extension, excluding the parent path (e.g., /refs/reference.fasta -> reference)
    ch_fasta = [ [ id: ch_reference.getSimpleName() ], ch_reference ]
    ch_multiqc_files = channel.empty()

    //
    // MODULE: Create the reference FASTA index with SAMTOOLS_FAIDX
    //

    SAMTOOLS_FAIDX ( [ [ id: ch_reference.getSimpleName() ], ch_reference, [] ], false )

    //
    // MODULE: Create the alignment index with MINIBWA_INDEX
    //

    MINIBWA_INDEX ( ch_fasta )
    ch_index = MINIBWA_INDEX.out.index // channel: tuple val(meta2), path(index)

    //
    // MODULE: Align reads with MINIBWA_MAP
    //

    MINIBWA_MAP ( ch_reads, ch_index, ch_fasta, true )
    ch_bam = MINIBWA_MAP.out.aligned.map{ meta, bam -> [ meta, bam, [] ] }
    ch_samtools_index = SAMTOOLS_FAIDX.out.fai.map{ meta, fai -> [ meta, ch_reference, fai ] }

    //
    // MODULE: Calculate alignment coverage with SAMTOOLS_COVERAGE
    //

    SAMTOOLS_COVERAGE ( ch_bam, ch_samtools_index )
    ch_multiqc_files = ch_multiqc_files.mix(SAMTOOLS_COVERAGE.out.coverage.map{ _meta, file -> file })

    emit:
    bam     = MINIBWA_MAP.out.aligned // channel: [ val(meta), [ bam ] ]
    multiqc = ch_multiqc_files
}
```

### 2E: Implement Top-Level Dataflow Logic

The `READMAP` workflow coordinates dataflow between preprocessing and mapping. It declares the workflow inputs, conditionally runs `PREPROCESSING`, resolves the optional adapter and reference paths, passes the resulting reads to `MAPPING`, and collects report inputs for MultiQC.

Add these includes to the top of `workflows/readmap.nf` after implementing the subworkflows and required modules:

```groovy
include { PREPROCESSING          } from '../subworkflows/local/preprocessing'
include { MAPPING                } from '../subworkflows/local/mapping'
```

Update the existing `READMAP` workflow in `workflows/readmap.nf` with this excerpt. Keep the generated version-collation and MultiQC code represented by `// ... (truncated)` unchanged.

```groovy
workflow READMAP {

    take:
    ch_samplesheet // channel: samplesheet read in from --input
    multiqc_config
    multiqc_logo
    multiqc_methods_description
    outdir

    main:
    def ch_versions = channel.empty()
    def ch_multiqc_files = channel.empty()

    //
    // SUBWORKFLOW: preprocessing
    //

    if (!params.skip_qc) {
        // Resolve the optional adapter file when the parameter is set.
        // checkIfExists: true raises an error if the supplied path does not exist.
        // Otherwise, pass the empty list [] to indicate that the optional input is not provided.
        def adapters = params.adapters ? file(params.adapters, checkIfExists: true) : []

        PREPROCESSING ( ch_samplesheet, adapters )
        ch_reads = PREPROCESSING.out.reads
        ch_multiqc_files = ch_multiqc_files.mix(PREPROCESSING.out.multiqc)

    } else {
        ch_reads = ch_samplesheet
    }

    //
    // SUBWORKFLOW: mapping
    //

    MAPPING ( ch_reads, file(params.reference) )
    ch_multiqc_files = ch_multiqc_files.mix(MAPPING.out.multiqc)

    //
    // Collate and save software versions
    //

// ... (truncated)
}
```

!!! note "Optional Adapter Input"
    The [**conditional expression**](# "An expression that selects a value based on whether a condition is true or false") resolves `params.adapters` with `file(..., checkIfExists: true)` when a path is supplied, causing a missing file to raise an error immediately. When the parameter is unset, `[]` indicates that the optional adapter input is not provided, following the nf-core convention for optional file inputs.

## 3: Validate and Run the Pipeline

### 3A: Lint the Pipeline

Because this workshop intentionally creates the pipeline without a Git repository, disable the Git-dependent `container_configs` lint test. Add this entry under the existing `lint:` section in `.nf-core.yml`:

```yaml
lint:
  container_configs: false
```

Check if the pipeline is compliant with nf-core standards:

```bash
nf-core pipelines lint
```

For the error `stderr: 'error: The following untracked working tree files would be overwritten by checkout:`, move the cached module clone aside and retry:

```bash
mv ~/.config/nfcore/nf-core/modules \
    ~/.config/nfcore/nf-core/modules.stale-$(date +%Y%m%d%H%M%S)
```

!!! tip "Best Practice"
    Before publishing a pipeline to nf-core, it must pass all required lint checks. The `--fix` option can automatically resolve some issues. Not every lint warning or failure must be addressed in every project, but each item reported by the linter should be reviewed no matter the project.

### 3B: Run the Test Profile on HPC

```bash
# Ensure Nextflow uses designated version
export NXF_VER='26.04.4'

nextflow run . \
    --outdir testing/readmap_test \
    -profile test,singularity,hpc
```

!!! tip "Best Practice"
    Setting `NXF_VER` in production pipeline job scripts is a robust way to ensure the Nextflow version does not accidentally change because of [**environment drift**](# "Unplanned changes to software or configuration over time").

Review `testing/readmap_test/multiqc/multiqc_report.html` and
`testing/readmap_test/pipeline_info/execution_report*.html`. Open the files in
a browser for the best viewing experience.

### 3C: Clean Nextflow Work Files

Nextflow work directories can accumulate large intermediate files such as BAM and FASTQ. After the final outputs have been verified and a run no longer needs to be resumed, remove its cached work files with [`nextflow clean`](https://docs.seqera.io/nextflow/reference/cli#clean "Removes cache and work directories from previous executions"). For introductory operational guidance on cache paths, cleanup, and troubleshooting, review [*Running Nextflow Pipelines on HPC*](running-nextflow-pipelines-on-hpc.md).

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

!!! tip "Reference Implementation"
    A completed version of this workshop pipeline is available on the [`readmap` branch](https://github.com/Ethan-Hetrick/nextflow_training_full_course/tree/readmap) of the training repository. It is also the starting point for [*Engineering Production-Ready Nextflow Pipelines*](engineering-production-ready-nextflow-pipelines.md).

## AI-Assisted Pipeline Development

A team at Seqera published [a guide](https://rewrites.bio/) to principles for developing bioinformatics tools with [**AI**](# "Computational methods that perform tasks associated with human intelligence"). It discusses practical considerations for AI-assisted bioinformatics development.

[**Agent mode**](https://docs.seqera.io/nextflow/reference/env-vars#nxf_agent_mode "A Nextflow mode that structures logs for AI agents") was added in Nextflow 26.04. Set `export NXF_AGENT_MODE=true` before a run to format logs for machine readability. This can support iterative AI-assisted development and advanced log parsing.

[*nf-core and AI*](https://nf-co.re/blog/2026/statement-on-ai) provides an nf-core perspective on using AI for Nextflow development.

## Related Training

- For production-oriented testing, dataflow, and resource-tuning practices, see [*Engineering Production-Ready Nextflow Pipelines*](engineering-production-ready-nextflow-pipelines.md).
- Compare all available courses and reference articles in the [Nextflow training overview](index.md).

## Completion Checklist

- [x] The pipeline data flow was defined before implementation.
- [x] An nf-core pipeline template was created with the pinned tool versions.
- [x] Test data, the test profile, pipeline parameters, and institutional configuration were added.
- [x] The parameter schema passes `nf-core pipelines schema lint`.
- [x] Required nf-core modules were installed at the specified revision and configured without editing their source.
- [x] Preprocessing and mapping were implemented as local subworkflows.
- [x] The top-level workflow handles optional inputs and supplies reports to MultiQC.
- [x] The pipeline passes `nf-core pipelines lint`.
- [x] The HPC test-profile run completed and its MultiQC and execution reports were reviewed.
- [x] Final outputs were verified before Nextflow work files were removed.

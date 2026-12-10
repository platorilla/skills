# Smell pack: jenkins

Jenkins pipelines (`Jenkinsfile`) and shared libraries (`vars/`, `src/`). Each smell is a `judgement` finding, written as "Possible <name>". A smell marked `(house)` has no published source.

- **Controller-Side Work:** heavy Groovy computation, file parsing, or network calls run in the pipeline script, which executes on the controller, instead of in a step on an agent. Source: https://www.jenkins.io/doc/book/pipeline/pipeline-best-practices/, https://www.jenkins.io/doc/book/pipeline/scaling-pipeline/
- **Groovy As Main Logic:** Groovy carries the main work of the pipeline, instead of connecting shell or script steps that do the work. Source: https://www.jenkins.io/doc/book/pipeline/pipeline-best-practices/
- **Captured Heavy State:** a local variable holds a large or non-serializable object across steps, so it becomes part of the durable pipeline state. Source: https://www.jenkins.io/doc/book/pipeline/pipeline-best-practices/
- **Steps In NonCPS:** a method marked `@NonCPS` calls a pipeline step. Source: https://www.jenkins.io/doc/book/pipeline/cps-method-mismatches/
- **Interpolated Secret:** a credential goes into a double-quoted Groovy string, so Groovy expands it instead of the shell. Source: https://www.jenkins.io/doc/book/pipeline/jenkinsfile/
- **Missing Timeout:** a pipeline or a long stage has no `timeout`, so a hung run holds its executor until someone aborts it. Source: https://www.jenkins.io/doc/book/pipeline/syntax/
- **Unpinned Library:** a `@Library` annotation or a `library` step has no version, so the library code can change without a review of this pipeline. Source: https://www.jenkins.io/doc/book/pipeline/shared-libraries/
- **Untrusted Library Source:** a library loads from a repository where people other than the Jenkins administrators can push. Source: https://www.jenkins.io/doc/book/pipeline/shared-libraries/
- **Step And Log Flood:** a pipeline runs many small sequential steps of one type, or writes large logs, where one step or less output does the same work. Source: https://www.jenkins.io/doc/book/pipeline/scaling-pipeline/
- **Durability Mismatch:** a pipeline that needs an audit record uses performance-optimized durability, or a routine pipeline uses maximum durability. Source: https://www.jenkins.io/doc/book/pipeline/scaling-pipeline/
- **Global Agent:** the top-level `agent` gives every stage the same executor, where stages can declare their own agent under `agent none`. Source: https://www.jenkins.io/doc/book/pipeline/syntax/
- **Input Holds Executor:** an `input` step runs inside a `node` or a stage agent, so it holds an executor while it waits for a person. (house)

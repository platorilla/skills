# Smell pack: prose

Architecture documents: ADRs, design docs, architecture overviews, and `CONTEXT.md`. Each smell is a `judgement` finding, written as "Possible <name>". A smell marked `(house)` has no published source.

- **Decision Without Considered Options:** an ADR records the chosen option, but not the options that were weighed against it. Source: https://adr.github.io/madr/, https://docs.arc42.org/section-9/
- **Decision Without Rationale:** a decision is stated with no reasons or criteria behind it. Source: https://docs.arc42.org/section-9/
- **One-Sided Consequences:** the consequences list only the positive effects of the decision. Source: https://www.cognitect.com/blog/2011/11/15/documenting-architecture-decisions
- **Missing Status:** an ADR has no status such as proposed, accepted, deprecated, or superseded. Source: https://www.cognitect.com/blog/2011/11/15/documenting-architecture-decisions
- **Decision Edited In Place:** the text of an accepted ADR changes to a different decision, instead of a new ADR that supersedes it. Source: https://www.cognitect.com/blog/2011/11/15/documenting-architecture-decisions
- **Orphaned Supersession:** an ADR is marked superseded or deprecated, but does not name the ADR that replaces it. Source: https://adr.github.io/madr/
- **Solution In Context:** the context section names the chosen design, instead of the forces that shaped the decision. Source: https://www.cognitect.com/blog/2011/11/15/documenting-architecture-decisions
- **Vague Relationship:** a line in a diagram has no label, or a one-word label such as "Uses" that does not say what flows or why. Source: https://c4model.com/diagrams/notation
- **Diagram Without Key Or Scope:** a diagram has no key for its notation, or no title that says its type and scope. Source: https://c4model.com/diagrams/notation, https://c4model.com/diagrams/checklist
- **Missing Non-Goals:** a design doc does not list the things that could reasonably be goals but are excluded. Source: https://www.industrialempathy.com/posts/design-docs-at-google/
- **Single-Design Proposal:** a design doc proposes one design and gives no alternatives that could reach a similar outcome. Source: https://www.industrialempathy.com/posts/design-docs-at-google/
- **Implementation Manual:** a design doc says how the work will be built, but not the trade-offs or the reasons for the choices. Source: https://www.industrialempathy.com/posts/design-docs-at-google/
- **Glossary Drift:** a document uses a term with a meaning that differs from its definition in `CONTEXT.md`, or uses a synonym for a defined term. (house)

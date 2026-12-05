---
name: bootstrap-domain-docs
description: Backfill GLOSSARY.md and ADRs for an existing codebase. Scans the code for candidate domain terms and hard-to-reverse decisions, then grills the user to confirm each one before writing. Use when a repo has code but no glossary or ADRs, or the user wants them generated from existing code.
disable-model-invocation: true
---

# Bootstrap domain docs

An existing codebase already holds a domain model; nobody has written it down. This skill writes it down from two sources, in order:

- **The code** says _what_ exists: the names in use and the choices already made.
- **The user** says _what it means_ and _why_: which name is canonical, what a term excludes, what was traded off.

Neither is enough alone. A scan with no interview yields a glossary of implementation details and ADRs with invented reasons. An interview with no scan asks the user for facts the code already holds.

## 1. Orient

Read `docs/agents/domain.md` for where the glossary and ADRs live (single-context or multi-context). If it is missing, use the single-context default (`GLOSSARY.md` and `docs/adr/` at the repo root) and mention `/setup-oro-skills`.

Read any `GLOSSARY.md` and ADRs that already exist. This skill adds to them and flags conflicts; it never rewrites a term or decision that is already recorded without the user saying so.

## 2. Scan the code (no questions yet)

Finding facts is your job. In a large repo, dispatch exploration subagents with fresh context windows, one per area, and have each return its candidates. If `graphify-out/graph.json` exists, query the graph before reading files.

Collect two lists.

**Candidate terms.** Domain nouns and verbs, not technical ones: the names of entities, types, tables, routes, events, states, roles and user-facing copy. For each, note:

- where it appears (a few pointers, not every hit);
- **synonyms**: two names that look like one concept (`Customer` in billing, `User` in auth, `Account` in the UI);
- **overloads**: one name doing more than one job;
- lifecycle states and the rules the code enforces on it (an Order cannot be cancelled once shipped).

Leave out anything that is purely implementation: `Repository`, `Handler`, `DTO`, framework names.

**Candidate decisions.** Choices visible in the code that look hard to reverse: the data store and its shape, sync or async boundaries, the auth and tenancy model, event sourcing or CRUD, a build-or-buy choice, a module boundary that cuts against the grain. For each, note:

- what the code shows was chosen;
- the alternative a reader would expect, if one is obvious;
- any stated reason you found (commit messages, README, comments, an issue the commit names). Quote it; do not infer one.

Then present both lists to the user as a short summary: counts, the synonyms and overloads found, and the candidate decisions. This is the agenda for step 3.

## 3. Grill

Call the Skill tool with "grill-with-docs", with the input "build the glossary for this codebase" and the two candidate lists as the agenda. It runs the interview in rounds and writes each term and ADR the moment it is settled.

Shape the rounds like this:

- **Terms first.** Each question offers your recommended canonical name and one-line definition, worded so "yes" accepts it. Put synonyms and overloads in the earliest rounds: every other definition depends on them.
- **Then decisions.** For each candidate, ask why it was chosen and what was rejected. Where you found a stated reason, offer it as the recommended answer.
- **Check answers against the code.** When the user's answer contradicts what the scan found, say so and ask which is right. A real contradiction is either a bug or a term that needs splitting.
- **Let the user add.** End the term rounds by asking what the scan missed: terms that live in conversation and not in the code.

## 4. Write

Writing follows the `domain-modeling` skill, which "grill-with-docs" has already loaded:

- A term goes into `GLOSSARY.md` only once the user has confirmed it, with no implementation detail.
- A decision becomes an ADR only when it passes all three tests there (hard to reverse, surprising without context, a real trade-off) **and** the user gave the reason. A decision whose reason nobody remembers is not an ADR: list it in the report instead.
- A synonym the user ruled against is recorded under the canonical term as a name to avoid. Do not rename it in the code here; that is separate work to offer at the end.

## 5. Report

Finish with:

- the terms added and the ADRs written, with paths;
- candidates the user dropped, in one line each;
- decisions left unrecorded because the reason is unknown;
- code that disagrees with the glossary as now written (the synonyms and overloads still in the code), offered as follow-up work, never done here.

---
name: implement
description: "Implement a piece of work based on a spec or set of tickets."
disable-model-invocation: true
---

Implement the work described by the user in the spec or tickets.

If the user passes a ticket reference, fetch it (and its spec, if any) from the issue tracker and state its title before starting. If the reference is ambiguous, ask.

Call the Skill tool with "tdd" where possible, at pre-agreed seams. Its tests are written by the `oro-tester` subagent and locked before you write the code; you never edit them.

Run typechecking regularly, single test files regularly, and the full test suite once at the end.

Once done, commit your work to the current branch.

Then call the Skill tool with "blind-review" to review the work, with the commit you started from as the fixed point. Fix every `[P0]`–`[P2]` finding, commit the fixes on top and review again: at most 3 attempts, then stop and report the open findings.

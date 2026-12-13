---
name: pactolus-scope
description: Scope gate and planning for Pactolus. Use before adding, changing or removing any Pactolus behavior, setting, command or wrapped function; when the user reports a gap seen in game, theory-crafts the next feature, asks "should Pactolus do X", or asks for a plan or milestones. Use it even for small ideas, since each one must pass the envelope test before code is written.
---

# Pactolus scope and plan

Pactolus does one thing: answer other addons' Auctionator price, age and "is exact" lookups (and the update relay)
with Midas data, per caller. A new feature earns its place only if it makes that better. Quality over quantity: a
declined idea is a good outcome.

## 1. Evidence first
Turn the observation into a traced fact before proposing anything. Read the other addons' code and saved variables
(read-only): which function is called, by ID or by link, under which `callerID`, and what Pactolus answered
(`/pactolus item`, `/pactolus status`). Write down what is verified and what is assumed. Many "Pactolus gaps" are
callers that never ask Pactolus (by-ID calls, their own price books, drawn tooltip lines).

## 2. Envelope test
Proceed only if every answer is yes:
- Is it a lookup on `Auctionator.API.v1` or the update relay, or an explanation of Pactolus's own decision?
- Can it be done without editing another addon or copying Auctionator/MasterCraft data (both All Rights Reserved)?
- Does it behave when Auctionator is absent and when Midas is not ready yet?
- Is a right default better than a new setting? Add a setting only for a real, user-visible choice.

Out of the envelope, say so plainly and park it as a `Q-` row in `docs/plans/pactolus/REQUIREMENTS.md`. Do not build it.

## 3. Pick the tier
Use the tier table in `AGENTS.md`. A bug fix or small tweak is Tier 1: skip the rest of this skill once the envelope
test passes. One bounded feature is Tier 2: a short inline checklist. Anything multi-file, multi-system or
multi-session is Tier 3: steps 4 and 5 are required, not optional. The target is always `forever`.

## 4. Bounce options
Give two or three options with cost and what each leaves out, recommend one, and let the owner decide. Do not
invent limits on the owner's plans; ask only about what changes the design.

## 5. Record the decision (Tier 3; Tier 2 only if a `Q-` or `DEC-` is settled)
Use the next free IDs; keep each row to one or two sentences. Every `REQ-` maps to at least one matrix row, including
blocked, deferred or superseded ones (a replaced `REQ-` names its successor and the `DEC-`).
- `REQUIREMENTS.md`: a `REQ-` row with an acceptance a person can check in game, and a `DEC-` row with the reason and
  the rejected alternative.
- `IMPLEMENTATION-MATRIX.md`: an `IMP-` row (status `planned`).
- Larger work: `docs/plans/pactolus/<release>/M<n>-<name>.md` with Problem, Evidence, Decision, Tests, Acceptance,
  and a `README.md` there listing the milestones. Update the plan's Status when implemented.

Then hand over to `pactolus-change`.

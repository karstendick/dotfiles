---
name: exec-summary
description: Draft the weekly executive update — one short, plain-English post per Linear project, in the voice of Joshua's own Linear project updates — from the week's completed Linear issues, merged PRs and Security Report runs. Use when asked for an executive summary, an update to report up, or the project updates for the week. Shows drafts only; never posts to Linear.
---

# Weekly Executive Summary

Every week Joshua reports up to the executive team on what engineering shipped. The
deliverable is **one draft per Linear project**, ready to paste into that project's
update. It is not a list of tickets — `weekly-summary` is the detailed, engineer-facing
version, and this skill borrows its data gathering but not its output.

The updates report **how much engineering worked on, not just how much code shipped.**
Reviews, investigations, judgement calls and evidence are work, and they count, both in
ticket counts and in the security numbers. Never leave out work a person did because no
code change came of it.

**Show the drafts in chat. Never post a status update to Linear.** Joshua posts them himself.

## 1. Gather the week's data

Follow `weekly-summary` (`../weekly-summary/SKILL.md`) steps 1–5 exactly: the half-open
`[START, END)` window (default: the last 7 days, today exclusive), merged PRs bounded on
both ends, Done Linear issues filtered by `completedAt` yourself, the two-way PR↔ticket
cross-reference, and the security-finding counts from every Security Report run in the
window. Those rules exist because each one was once gotten wrong; don't shortcut them.

Read PR bodies for the "why" of each change — the summary lines need outcomes, and titles
alone rarely say what got better for whom.

## 2. Calibrate on Joshua's recent updates

```
mcp__linear-server__get_status_updates  type: project  createdAt: -P42D  orderBy: createdAt
```

Read the last several weeks of his updates and match them: length, tone, what gets a
number, what gets left out. As of 2026-11 they look like this:

> We closed 14 tickets this week. We shipped several improvements to how clients are linked
> to HubSpot data. We also shipped improvements to tasks and cross-sell opportunities.

> We maintained zero security vulnerabilities by the end of every day, fixing new findings
> same day. We addressed 5 high, 3 medium, and 2 low-severity findings.

If his recent style has drifted from the rules below, follow his updates.

## 3. Make sure every completed ticket has a project

Ticket counts come from each ticket's Linear **project field** — that's what his updates
count. Before drafting, list every ticket completed in the window whose project is null,
with a link and a suggested project for each, grouped by suggestion. Alarm-labeled tickets
filed by the alarm investigation usually belong in Foundational engineering; Aikido
dependency-upgrade tickets usually belong in Compliance.

**Ask before assigning.** Joshua decides where a ticket goes. Once he confirms, set them with
`save_issue` (`project: <name>`), then re-read each with `get_issue` — the `save_issue`
echo can omit the project even when the write succeeded.

Count tickets per project only after this step, so the counts cover all of the week's work.

## 4. Draft one update per project

One section per project that had work this week. Skip projects with none — don't write
"no updates."

Each update:

- Opens with **"We closed N tickets this week."** using the project-field count.
- Follows with 1–3 outcomes, as short sentences or bullets, in plain English an executive
  can read without context: what users or the business can now do, what risk went away,
  what got faster or cheaper. Say *what* changed, not how it was built.
- Has **no ticket numbers, PR numbers, line counts, author counts, file names, or
  library/package names**. Name a vendor or person only where an executive would know them
  (Redbird, Betsy, Epic, HubSpot, AWS).
- Says **"started"** or "began" for work whose ticket is still In Progress, even if PRs merged.
- Treats a production incident as a story about the fix: what monitoring caught, that it
  was fixed (same day, if so), and what now prevents it.
- Describes continuing multi-week work as progress on it, not as new work.

### Compliance

Lead with the Security Report numbers from `weekly-summary` step 5, in his phrasing:
"We addressed 1 critical, 2 high, 1 medium, and 2 low-severity vulnerabilities." Say
whether each was fixed the same day it was found, and whether the report held at zero at
the end of every day.

- **Count the work the team did, not only the code it changed.** A finding is addressed if
  a merged change fixed it, *or* if a person reviewed it and closed it on their judgement:
  dismissed it as a false positive, ruled it not exploitable, or formally excepted it with a
  recorded reason. That review is engineering work, and leaving it out undercounts the
  week. Count these at their severity, in the same totals as the fixed ones. This overrides
  `weekly-summary` step 5's "leave it out, or footnote it" for any finding with a person's
  decision behind it.
  - Find the decision in a Compliance ticket or PR from the week (e.g. "Dismiss Aikido
    secret-scan false positives…"), or in Aikido's activity log, which names who ignored it.
  - Word it honestly: say "fixed" only when a merged change fixed it, and say a judgement
    call was reviewed. For example: "We addressed 2 high and 3 low-severity findings. We
    fixed the 2 high and reviewed the 3 low, which turned out to be false positives."
  - Leave out only a finding that disappeared with no person behind it: Aikido's own AI
    auto-ignore, or a finding that vanished with no ticket, PR or logged human decision.
    State that it opened, not that it closed, and flag it in the notes (step 5).
  - If you can't tell whether a person decided, count it and say so in the notes. Never
    drop a finding silently.
- **Report auditor findings separately** from the scanner counts — e.g. "We also closed 6
  findings from our auditor's AWS review (4 high, 2 medium)" — then bullet the
  meaningful ones as outcomes. Their severities come from the ticket titles
  (`Security (high) …`). Audit tickets closed with evidence rather than a change still count.
- A finding deferred only because no patched release exists yet is not "addressed": that
  is waiting, not work. A finding someone reviewed and formally excepted with a recorded
  reason counts, under the rule above.

## 5. Notes for Joshua, after the drafts

Below the drafts, a short list of anything he should decide before posting, such as:

- A duplicate ticket inflating a count (and the count without it).
- A security finding that vanished with no fix and no person's decision behind it.
- Projects skipped for having no work.
- Ticket counts that changed because of step 3.

Keep it to what changes what he posts. No process commentary.

## Output

```markdown
**<Project>**

We closed <N> tickets this week. <Outcome sentence.>

* <Outcome bullet, if the update needs a list.>

---

**<Next project>**
…

---

<Notes for Joshua>
```

End with a `result:` line naming the week and the per-project ticket counts.

# Agent Building Competition: criteria (Dec 5, 2026)

Pulled from the Discord server (#announcements, #general, #finding-teams, Events) and the kickoff slides.
Source files in this folder: `kickoff-slides.pdf`, `judging-rubric.md`, `credits.md`.

## The brief

**Build an AI agent people can text.** "Anything that uses Keiki and eve."
- Keiki (https://onkeiki.com/) is the texting layer (iMessage / RCS). **Every team gets a phone number to test with.**
- eve is Vercel's agent runtime. Optional, but it unlocks a second prize track.
- Team size 1 to 4.

## Deadline and schedule

| Time | What |
|---|---|
| **4:30 PM** | **Submissions close (online)** |
| 5:00 to 6:30 PM | Demos and judging. Top 10 teams are picked to present. |
| 6:30 PM | Awards |

## What to submit

1. **Every team (Best Use of Keiki): a demo video.** Show the texting agent and what it does.
   - Organizer in #general: IRL video or screen capture both fine. **Must be uploaded to YouTube.**
     The reply said "Couldn't be unlisted" (likely a typo for "Could be unlisted"). Safest: make it **Public**.
2. **Best Use of eve (optional side track): an open-source GitHub repo** with the eve app in it. Public repo required.

Submission link: **not posted anywhere in the Discord yet** ("submit online"). Ask an organizer.

## Main judging: Best Use of Keiki (100 pts)

Four categories, each rated 1 to 5 and multiplied by 5 (25 pts each). Judges' totals are averaged.

| Category | What they look for |
|---|---|
| Real-World Impact | A meaningful problem, a clear user, convincing practical value |
| Functionality & Execution | It actually works end to end. **Substance over polish.** |
| Agentic Capabilities & Keiki Integration | Planning, tools, multi-step actions, decisions, context. **Meaningful use, not feature count.** |
| Innovation & Creativity | Original, clever, ambitious or surprising |

Prizes: Grand $1,000 + 1,000 Keiki + 1,000 Devin Cloud credits. Runner-up $250 + same credits. 3rd $250.

Optional tracks (inspiration only, same rubric): Personal agents, Work & business agents, Wildcard / creative.
Possible optional awards: Best Personal, Best Business, Most Creative.

## Side track: Best Use of eve (out of 30)

Build an agent that **runs on eve** and that people text **through Keiki in iMessage**.
Demo a real message, the task eve performs, and the result back in the conversation.

| Score | 1 to 10 each |
|---|---|
| Usefulness | Clear problem, demo shows it doing the job |
| Creativity | What's original about the idea, or how eve and Keiki work together |
| Impact | What it lets the user do, time or effort saved |

Judges will **ask where human approval is needed and how the agent handles failure** (slides: "handling approvals over text and proper error handling"). Have a crisp answer and ideally show an approval-by-text step in the demo.

Prize: each teammate (up to 4) gets US$600 AI Gateway credits + US$1,200 Vercel platform credits.

## Gotchas seen in #general

- **Keiki RCS channel costs money.** Submitting an RCS agent for brand vetting is **$700 up front, then $200/month**, plus $0.01 per message. Someone asked if that's required; no answer yet. Use the free test number each team gets, and don't click "Submit and pay $700".
- Devin credit redemption: people saw "You're not on the list for this event" if not checked in.
- Vercel credits: someone asked whether the Vercel email must match the Luma email. Unanswered.
- A demo bot was seen stuck in a loop re-sending its intro. Guard against loops and duplicate replies.

## Credits

See `credits.md`. Keiki `KEIKI-HACKATHON`, Vercel `VANSPACE-DEC5`, Devin via https://www.trydevin.ai/agent-building-competition.

## Re-check at 2:37 PM (Discord + Luma)

- Discord: nothing new in #announcements since the 11:18 AM credits post. #general has no submission link.
  Events tab is empty. Search for "submission" finds only the 12:54 PM video question.
- Luma (https://luma.com/vanspace-bkv7): schedule says **4:30 p.m. Project submissions**, demos 5:00-6:30, awards 6:30.
  The page's "What to build" line: the demo should **make the task clear, show the agent working, and explain its
  human-approval steps and failure handling.** "Each participant must register separately" on Luma.
- Still no submission form or link anywhere. Ask an organizer (hosts: Gavin Ching, Jory).

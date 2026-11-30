# Feedback loops for a bug

Reference for the Diagnose step. A **loop** is one command that goes **red** on this bug and green once it's fixed. With a tight loop you will find the cause; without one, reading code only builds a story.

## The ladder

Take the first rung that reaches the bug. Go down a rung only when the one above can't reach it, and note why: `diagnosis.md` lists the rungs you tried.

1. **A failing test** at the lowest seam that shows the bug: unit, then integration, then end-to-end.
2. **A CLI call** with a fixture input, its output compared with a known-good literal.
3. **A curl or HTTP script** against a running dev server.
4. **A replayed capture**: a real request, payload or event log saved to a file and run through the code path alone.
5. **A throwaway harness**: the smallest part of the system that runs the bug's code path from one function call.
6. **A headless browser script** (Playwright, Puppeteer) that drives the UI and asserts on the DOM, the console or the network.
7. **A property or fuzz loop**, when the output is only sometimes wrong: many random inputs, stopping at the first that fails. Keep that input.
8. **A differential loop**: the same input through the old and the new version, or two configs, and a diff of the output.
9. **A bisection harness**, when it used to work: a script `git bisect run` can call.
10. **The user in the loop**, last: a script that tells them each step to do and captures what they see.

A dev server, a headless browser or a harness that fans out is a heavy process. Start it within the limits the repo's agent docs give, and stop it, by its PID, when the loop has done its job.

## Tighten it

A loop is **tight** when it is:

- **Red on the symptom**: it asserts what the user saw (the message, the wrong value), not "it didn't crash".
- **Deterministic**: the same verdict every run. Pin time, seed randomness, use a temp folder, cut the network.
- **Fast**: seconds. Cache the setup, skip unrelated start-up, narrow the scope.
- **Yours to run**: one command, unattended.

## Flaky bugs

"Sometimes" often means an order or a timing the user can't see. When you can name it and one test pins it (two calls with no wait between, a write held open), that test is the loop and the rest of this section doesn't apply.

Otherwise aim for a higher rate before a clean repro: loop the trigger a hundred times, run copies side by side, add load, narrow the timing window with an injected sleep. At one run in two it is debuggable; at one in a hundred it isn't, so keep raising the rate.

Then find what the failure depends on (an order, a clock, a seed) and pin it, so the test you commit fails every run. A test that fails only sometimes is never committed. When you can't pin it, the loop is a repro script that runs the trigger N times and exits red on the first failure, with N high enough that it has failed on every run of the script so far.

## Slow, not wrong

For a performance regression, measure before you read: a timing harness, a profiler, a query plan. Record the baseline and what the user saw. Bisect when it used to be fast.

The test you commit asserts on a count the cause changes (queries, calls, renders, bytes read), never on wall time, which varies with the machine.

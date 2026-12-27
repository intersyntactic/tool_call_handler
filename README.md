# is_tool_call_handler

What an intersyntactic tool does when it is called. A tool's code returns a
`Result`: its answer (`Done`), why it has none (`Failed`), or `NeedsAction`:
it needs one `is_action_vocabulary` `Action` carried out first (which the
flight director decides), and goes on with what became of it. Whoever runs
the tool carries each action out through a `CarriesOutActions` and tells
the model what it ends in.

```dart
final dart = ProgramName.parse('dart')!;

Result<RunResult> result = NeedsAction.outputOf(
  WriteAction(file),
  then: (wrote) => switch (Args.parse(['format', file.path.value])) {
    final args? => NeedsAction.outputOf(
      RunAction(dart, args),
      then: Done.new,
    ),
    null => const Failed('a program cannot be given this path'),
  },
);

while (result is NeedsAction<RunResult>) {
  result = await result.next(carrier);
}
// result is now Done(runResult) or Failed(why, whatWouldFixIt: ...).
```

- `NeedsAction.outcomeOf(action, then: ...)` and `NeedsAction.outputOf(action,
  then: ...)`: a `NeedsAction`. Each `Action` case carries its own input,
  so `WriteAction('text')` does not compile, and `then` takes the action's
  own output type: `then: (String text) => ...` on a `WriteAction` does not
  compile either. `outcomeOf` gives `then` the `Outcome` (ran, nothing ran,
  or stopped partway); `outputOf` gives it only the output, and fails the
  tool when nothing ran or the action stopped partway, with why and, if the
  outcome says, what would fix it. To tell the model which steps finished,
  use `outcomeOf`. They are static methods, not constructors, because a Dart
  constructor cannot take the action's output type as a type parameter.
- `result.next(carrier)`, on a `NeedsAction`: carries the action out
  through `carrier`, a `CarriesOutActions` (in a trajectory, the agent loop
  proposes each for the flight director to decide and the logbook to keep;
  in a test, a fake with one method), and gives the result it leads to.
- `result.map(f)`: the same steps, with `f` applied to the answer once
  there is one.

The library imports `is_action_vocabulary` and `is_outcome_vocabulary`, and
no runner, client or effect; a test reads every directive's URI from Dart's
parse tree and holds it to that.

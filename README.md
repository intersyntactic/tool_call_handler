# is_tool_call_handler

What an intersyntactic tool does when it is called. A tool's code returns a
`Result`: its answer (`Done`), why it has none (`Failed`), or `NeedsAction`:
it needs one `is_action_vocabulary` `Action` carried out first (which the
airlock decides), and goes on with what became of it. A tool is its
definition from `is_tool_definition_vocabulary`: what the model sees, what a
call takes and what it returns. It does not carry what it does: that is passed to `handledBy`,
so one definition can be handled differently in different programs.

```dart
final dart = ProgramName.parse('dart')!;

final writeAndFormat =
    ToolSpec<FileText, RunResult>(
      name: ToolName.of('write_and_format'),
      description: 'Writes a Dart file, then formats it.',
      input: Input.fields2(
        Field(VouchedText.constant('path'), Schema.string()),
        Field(VouchedText.constant('text'), Schema.string()),
        (String path, String text) => FileText(RelativePath(path), text),
      ),
      output: runResultOutput,
    ).handledBy(
      (file) => NeedsAction.outputOf(
        WriteAction(file),
        then: (wrote) => switch (Args.parse(['format', file.path.value])) {
          final args? => NeedsAction.outputOf(
            RunAction(dart, args),
            then: Done.new,
          ),
          null => const Failed('a program cannot be given this path'),
        },
      ),
    );

final response = await writeAndFormat.reply(input, carrier);
// response.forModel, response.isError: the call's tool result.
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
- `spec.handledBy(does)`: a `ToolHandler<I, O>`. `does` is given a call's
  input and returns the actions it takes and the answer they lead to, a
  `Result<O>`; it touches nothing. It must take the
  definition's `I` and end in its `O`, or it does not compile.
- `handler.reply(json, carrier)`: reads the input with the definition,
  carries out each action through `carrier`, a `CarriesOutActions` (in a
  trajectory, the agent loop proposes each for the airlock to decide and
  the logbook to keep; in a test, a fake with one method), and renders `Done`
  with the definition's `Output`. An input
  the definition refuses, and a `Failed`, become a `ToolResponse` with
  `isError`. A failure after an action that may have changed something also
  tells the model that part of the call may already have been done.
- `runResultOutput`: an `Output` for a tool whose answer is an
  `is_program_request_vocabulary` `RunResult`: how it ended (`exit 0`,
  `killed: why`, or a program's refusal) and its stdout and stderr, both
  always shown, or that they were not kept. A built file is told by its
  size, media type and sha256, and a text window by where it sits in the
  whole text; a run that should have given one and didn't says no answer
  was accepted.
  Exit 0 is not a measurement.

The library imports `is_action_vocabulary`, `is_outcome_vocabulary`,
`is_program_request_vocabulary` and `is_tool_definition_vocabulary`, and no
runner, client or effect; a test
reads every directive's URI from Dart's parse tree and holds it to that.

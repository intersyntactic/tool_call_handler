# Changelog

## 0.7.0

- Breaking: depends on `is_action_vocabulary` ^0.6.0, on
  `is_conversation_vocabulary` ^0.17.0, where a post's outcome is one
  `PostedMessage` form for any well-formed platform name. `Action` comes
  from it, so the move is breaking here too.
- Breaking: depends on `is_tool_definition_vocabulary` ^0.14.1, on
  `is_tool_expression_vocabulary` ^0.4.0, whose text values refuse lone
  surrogates and noncharacters and whose `ParameterName.limits` and
  `RecordKey.limits` are now `.rules`.
- `is_program_request_vocabulary` ^0.8.1, where a built file carries the
  media type its flight rule set: `runResultOutput` tells the model it
  beside the file's size and sha256. Carries 0.5.1's handling of every
  `RunResult`. There is no 0.6.0.

## 0.5.1

- Depends on `is_program_request_vocabulary` ^0.8.0, `is_action_vocabulary`
  ^0.4.1 and `is_tool_definition_vocabulary` ^0.13.2, the r4 line's move
  to program_request 0.8.0.
- `runResultOutput` tells the model every `RunResult` 0.8.0 has. A run
  whose stdout went to a built file or a text window and that ended
  without that answer says no answer was accepted and its output was not
  kept, so an exit 0 there doesn't read as success. A built file is told
  by its byte count and sha256, never its bytes. A text window gives the
  program's release, which code points it covers of how many, and its
  text. Both say stderr was not kept. A refusal gives the release, the
  reason and the line, when it names one.

## 0.5.0

- Breaking: depends on `is_action_vocabulary` ^0.4.0, where a fetch or web
  request names the `account` it goes as, not a `signIn`, and on
  `is_tool_definition_vocabulary` ^0.13.1, on `is_model_vocabulary` ^0.10.0.
  `Action` comes from the first, so the move is breaking here too. No code
  change in `lib`.

## 0.4.0

- Breaking: depends on `is_action_vocabulary` ^0.3.0, which moves to
  `is_file_request_vocabulary` ^0.9.0 and through it to
  `is_trajectory_os_user_vocabulary` ^0.4.0. `Action` comes from it, so the
  move is breaking here too. No code change in `lib`.

## 0.3.0

- Breaking: depends on `is_program_request_vocabulary` ^0.7.0, where `Args`
  is built with `Args.parse`, null for an argument a program can't be given
  (a lone surrogate or a noncharacter), and on `is_action_vocabulary`
  ^0.2.0, which moves to it. `RunAction` and `RunResult` come from these,
  so the move is breaking here too. The example refuses the call when
  `Args.parse` gives null. No code change in `lib`.

## 0.2.0

- Breaking: when an action under `NeedsAction.outputOf` fails, the model is
  also told what would fix it, when the outcome says: waiting, a change to
  the setup, or a different request. `Failed` carries it as
  `whatWouldFixIt`, so a tool that uses `outcomeOf` can give it too.
- Breaking: when a tool fails after an action that may have changed
  something, `ToolHandler.reply` adds that part of the call may already have
  been done. This covers an earlier action in the same call, and a tool that
  uses `outcomeOf`. A write, a program, web requests and a post count unless
  nothing ran; a fetch counts only when it stopped partway, as the flight
  rules count it; a read and a model call never do.
- Breaking: the model is told a `Failed`'s `why` on one line, so text it
  quotes from a website cannot add a line that looks like this package's
  own.
- The output of finished steps is still left out of a failure: a tool that
  can finish some steps and not others uses `NeedsAction.outcomeOf`, which
  gives `then` the whole `Outcome`.

## 0.1.0

`is_tool` renamed `is_tool_call_handler`, now the home of the tool
interface that was in `is_airlock_api` 0.43.0, reshaped around
`is_action_vocabulary`'s sealed `Action<O>`. `is_airlock_api` is no longer
a dependency.

- Breaking: `Result` is `Done`, `Failed` or `NeedsAction`: the tool needs
  one `Action` carried out before it can answer. `Action` now means what
  the airlock rules on, from `is_action_vocabulary`, whose every case
  carries its own input, so `WriteAction('text')` does not compile.
- Breaking: `run` and `runOrFail` are gone. A `NeedsAction` is built by
  `NeedsAction.outcomeOf(action, then: ...)`, whose `then` gets the
  `Outcome`, or `NeedsAction.outputOf(action, then: ...)`, whose `then`
  gets only the output and which fails the tool unless the action ran to
  the end. `then` takes the action's own output type; a test holds that by
  analysing calls with the wrong one.
- Breaking: `ProposesActions` is now `CarriesOutActions`, with
  `carryOut<O>(Action<O>)` returning `Outcome<O>`; `ToolHandler.reply`
  takes one.
- Breaking: depends on `is_program_request_vocabulary` `^0.6.0`, where
  `ExecResult` is `RunResult`, so `execResultOutput` is `runResultOutput`.
  What the model is told is unchanged.
- Depends on `is_action_vocabulary` `^0.1.0`,
  `is_tool_definition_vocabulary` `^0.13.0`, `is_outcome_vocabulary`
  `^0.5.0` and through them `checked_json` 0.7. A tool definition's `Field`
  takes its name as `VouchedText.constant('path')`.

## is_tool 0.25.0

- Depends on `is_airlock_api` `^0.39.0`, where the airlock records a deny
  on an entry it did not decide, and a reply writer that throws is denied
  as `ReplyDoesNotFitEndpoint`. `proposalRejectedToJson` is gone and
  `readFromHistory` moved to `AirlockDecisionEntry`; nothing here names
  either. No code change in `lib`.

## is_tool 0.24.0

- Depends on `is_airlock_api` `^0.38.0`, which moves to
  `is_conversation_vocabulary` `^0.9.0`, where printing a `ReplyText` or
  `GrantedReplyKey` shows its length rather than its text. Nothing here
  names either. No code change in `lib`.

## is_tool 0.23.0

- Depends on `is_airlock_api` `^0.37.0`, where refusals no longer quote
  their input and `WaitingToStart` moved to `is_trajectory_runner_api`.
  Nothing here names either, and the vocabulary versions are unchanged. No
  code change in `lib`.

## is_tool 0.22.0

- Depends on `is_airlock_api` `^0.36.0`, the checked_json 0.6 line, and
  moves to the vocabularies it pins: `is_program_request_vocabulary`
  `^0.4.0` and `is_tool_definition_vocabulary` `^0.11.0` (dev:
  `is_file_request_vocabulary` `^0.6.0`). No code change in `lib`.

## is_tool 0.21.0

- Depends on `is_airlock_api` `^0.32.0`, where an `Allow` holds what it was
  decided for, one case per kind of program. Nothing here builds or reads
  a decision, and the vocabulary versions are unchanged. No code change in
  `lib`.

## is_tool 0.20.0

- Depends on `is_airlock_api` `^0.31.0`, the web_address 0.2 line, and moves
  to the strict-JSON vocabularies it now pins: `is_program_request_vocabulary`
  `^0.3.0` and `is_tool_definition_vocabulary` `^0.10.0` (dev:
  `is_file_request_vocabulary` `^0.5.0`, `is_relative_path_vocabulary`
  `^0.2.1`). Nothing here names the types 0.31.0 changed. No code change in
  `lib`.

## is_tool 0.19.0

- Depends on `is_airlock_api` `^0.30.0`, which moves `LoopUser` and `Suit` to
  is_pool_user_vocabulary. Nothing here names them, and no wire format
  changed. No code change in `lib`.

## is_tool 0.18.0

- Depends on `is_airlock_api` `^0.29.0`, so on `checked_json` `^0.5.0` and
  `is_shapes` `^0.7.0`, and on `is_tool_definition_vocabulary` `^0.8.1`, the
  first release on checked_json 0.5. No code change in `lib`.

## is_tool 0.17.0

- Depends on `is_airlock_api` `^0.28.0`. No code change in `lib`.

## is_tool 0.16.0

- Depends on `is_airlock_api` `^0.27.0`, so on
  `is_conversation_vocabulary` `^0.3.0`. No code change in `lib`.

## is_tool 0.15.0

- No longer depends on `is_effects`, which is split into vocabularies.
  `ExecResult` comes from `is_program_request_vocabulary` `^0.1.0`, with
  the same JSON; import it from there. The example's `FileText` and
  `RelativePath` come from `is_file_request_vocabulary` and
  `is_relative_path_vocabulary`.
- Depends on `is_airlock_api` `^0.26.0` and `is_tool_definition_vocabulary`
  `^0.8.0`, so on `is_model_vocabulary` `^0.5.0`. No other code change in
  `lib`.

## is_tool 0.14.0

- Depends on `is_tool_definition_vocabulary` `^0.7.0`, `is_airlock_api`
  `^0.25.0` and `is_effects` `^0.19.0`, so on `checked_json` `^0.4.0`:
  the `JsonObject` that `ToolHandler.reply` takes is now one nothing can
  change. No code change in `lib`.

## is_tool 0.13.0

- Depends on `is_tool_definition_vocabulary` `^0.6.0`, the renamed
  `is_tools_api` (same types), in place of `is_tools_api`. Import
  `package:is_tool_definition_vocabulary/is_tool_definition_vocabulary.dart`.
- Depends on `is_airlock_api` `^0.24.0` and `is_effects` `^0.18.0`, so on
  `checked_json` `^0.3.0`. No code change in `lib`.

## is_tool 0.12.0

- Depends on `is_airlock_api` `^0.22.0`. No code change.

## is_tool 0.11.0

- Depends on `is_airlock_api` `^0.21.0` and `is_effects` `^0.17.0`.
- `ToolHandler.reply` takes a `ProposesActions`, `Crux`'s new name: an
  interface with one method, so a test can pass a fake.

## is_tool 0.10.0

- Depends on `is_tools_api` `^0.5.0`. No code change in `lib`.
- The README example names its tool with `ToolName.of('write_and_format')`,
  since `ToolSpec.name` is now a `ToolName`.

## is_tool 0.9.0

- Depends on `is_airlock_api` `^0.18.0` and `is_effects` `^0.15.0`. No code
  change in `lib`.
- The README example uses `runOrFail`, `runOrRefusal`'s new name. A program
  that stopped partway now reaches the model as an error starting
  `stopped partway:`, unlike one where nothing ran.

## is_tool 0.8.0

- Depends on `is_tools_api` `^0.4.0`. No code change.

## is_tool 0.7.0

- Depends on `is_tools_api` `^0.3.0`. No code change.
- The README example is compiled: it lives in `example/is_tool_example.dart`,
  and a test holds the README's copy to it.

## is_tool 0.6.0

- Depends on `is_airlock_api` `^0.17.0` and `is_effects` `^0.14.1`. No
  code change.

## is_tool 0.5.0

- Depends on `is_airlock_api` `^0.16.0` and `is_effects` `^0.13.0`. No
  code change.
- Docs say "the logbook" for what the airlock writes, and no longer say
  "host". The README example builds again: `RelativePath` in place of
  `PathInRepo`.

## is_tool 0.4.0

- Depends on `is_airlock_api` `^0.14.0`. No code change.

## is_tool 0.3.0

- Depends on `is_airlock_api` `^0.13.1` and `is_effects` `^0.12.0`. No
  code change.

## is_tool 0.2.0

Breaking. Brought up to `is_airlock_api` 0.9.0.

- `ToolHandler.reply(json, crux)` takes a `Crux` in place of an `Apex`,
  and runs each `Action` (was `Run`) through it.
- Docs say "actions" and "run through", not "runs" and "followed".
- Depends on `is_airlock_api` `>=0.9.0 <0.11.0` and `is_effects`
  `>=0.7.0 <0.9.0`, built and tested at both ends of each range.

## is_tool 0.1.0

- First release: `ToolHandler`, `handledBy`, `ToolResponse` and
  `execResultOutput`, an `is_tools_api` definition handled by `is_airlock_api`
  runs, moved out of `is_airlock_api` 0.1.0 (where `ToolHandler` was `Tool`).

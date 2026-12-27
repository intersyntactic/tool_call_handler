import 'package:is_action_vocabulary/is_action_vocabulary.dart'
    show Action, ActionCase;
import 'package:is_outcome_vocabulary/is_outcome_vocabulary.dart';
import 'package:is_program_request_vocabulary/is_program_request_vocabulary.dart'
    hide Output;
import 'package:is_tool_definition_vocabulary/is_tool_definition_vocabulary.dart';

import 'action.dart';

/// A definition, and how a call to it is carried out.
///
/// A tool is its definition, and does not carry what it does: that is
/// passed to [HandledBy.handledBy], so one definition can be handled
/// differently in different programs.
///
/// Made only by [HandledBy.handledBy], so what it does takes the
/// definition's [I] and ends in its [O]: a handler that gives a `String` for
/// a `ToolSpec<Args, RunResult>` does not compile.
final class ToolHandler<I, O> {
  const ToolHandler._(this.spec, this._does);

  final ToolSpec<I, O> spec;
  final Result<O> Function(I input) _does;

  /// A call taking [input], each action it needs carried out through
  /// [carrier], run through to what the model is told.
  ///
  /// Here, where [I] and [O] are known, so whoever holds a handler of
  /// unknown types never handles its input or output. An input the
  /// definition does not accept is an error naming the field; nothing is run
  /// for it. A failure after an action that may have changed something says
  /// so, whichever action failed.
  Future<ToolResponse> reply(
    JsonObject input,
    CarriesOutActions carrier,
  ) async {
    final I read;
    try {
      read = spec.input.read(input);
    } on JsonFieldException catch (e) {
      return ToolResponse._(e.message, isError: true);
    }
    final noting = _NotesChanges(carrier);
    var result = _does(read);
    while (true) {
      switch (result) {
        case Done(:final value):
          return ToolResponse._(spec.output.forModel(value), isError: false);
        case Failed(:final why, :final whatWouldFixIt):
          final mayBeDone = noting.mayHaveChangedSomething
              ? '\n$_mayBeDone'
              : '';
          return ToolResponse._(
            '${_onOneLine(why)}${_fixForModel(whatWouldFixIt)}$mayBeDone',
            isError: true,
          );
        case NeedsAction():
          result = await result.next(noting);
      }
    }
  }
}

/// [why] with its line breaks as spaces: it can quote a website, which must
/// not be able to add a line that looks like this package's own.
String _onOneLine(String why) =>
    why.replaceAll(RegExp(r'[\n\v\f\r\u0085\u2028\u2029]+'), ' ');

/// [fix] as a line of its own for the model, empty when the outcome didn't
/// say.
String _fixForModel(WhatWouldFixIt? fix) => switch (fix) {
  null => '',
  WhatWouldFixIt.wait => '\nWhat would fix it: waiting.',
  WhatWouldFixIt.changeSetup =>
    '\nWhat would fix it: a change to the setup it ran under, such as a key '
        'or a permission.',
  WhatWouldFixIt.changeRequest =>
    '\nWhat would fix it: a different request; the same one would fail the '
        'same way.',
};

const _mayBeDone =
    'Part of this call may already have been done. Check what was done before '
    'trying again.';

/// Carries out each action through [_carrier], noting whether any may have
/// changed something.
final class _NotesChanges implements CarriesOutActions {
  _NotesChanges(this._carrier);

  final CarriesOutActions _carrier;
  bool mayHaveChangedSomething = false;

  @override
  Future<Outcome<O>> carryOut<O extends Object>(Action<O> action) async {
    final outcome = await _carrier.carryOut(action);
    if (_mayHaveChangedSomething(action.actionCase, outcome)) {
      mayHaveChangedSomething = true;
    }
    return outcome;
  }
}

/// Whether an action of [actionCase] that came to [outcome] may have changed
/// something. A program can change anything. A fetch counts only when it
/// stopped partway, as the flight rules count it: they don't assume a GET is
/// safe to repeat.
bool _mayHaveChangedSomething(ActionCase actionCase, Outcome<Object> outcome) =>
    switch (actionCase) {
      ActionCase.read ||
      ActionCase.readBytes ||
      ActionCase.askTheModel => false,
      ActionCase.fetch => outcome is StoppedPartway,
      ActionCase.write ||
      ActionCase.run ||
      ActionCase.makeWebRequests ||
      ActionCase.post => outcome is! NothingRan,
    };

/// What the model is told of a call: [forModel], as its tool result, marked
/// [isError] when the call failed.
final class ToolResponse {
  const ToolResponse._(this.forModel, {required this.isError});

  final String forModel;
  final bool isError;
}

extension HandledBy<I, O> on ToolSpec<I, O> {
  /// This definition, handled by [does]: given a call's input, the actions it
  /// takes and the answer they lead to.
  ToolHandler<I, O> handledBy(Result<O> Function(I input) does) =>
      ToolHandler._(this, does);
}

/// A [RunResult] as the model is told it, for a definition whose answer is
/// one.
///
/// stderr is INCLUDED even on success, and how it ended is always stated. A
/// command that printed a warning and succeeded, and one that printed the
/// same text and failed, are different events; a transcript that shows only
/// stdout makes them identical. Exit 0 is not a measurement.
///
/// Output the run didn't keep, stderr included, is said to be not kept,
/// never shown as empty. A run that sent stdout to a built file or a text
/// window and ended without that answer says no answer was accepted, so an
/// exit 0 there doesn't read as one. A built file is told by its hash, size
/// and media type, never its bytes.
const runResultOutput = Output<RunResult>(_runForModel);

String _runForModel(RunResult result) => switch (result) {
  Exited(:final exitCode, output: null) => 'exit $exitCode; $_noAnswerAccepted',
  Exited(:final exitCode, :final output?) =>
    'exit $exitCode${_streamsForModel(output)}',
  Killed(:final why, output: null) =>
    'killed: $why; no exit code; $_noAnswerAccepted',
  Killed(:final why, :final output?) =>
    'killed: $why; no exit code${_streamsForModel(output)}',
  BuiltFileSaved(:final file, :final byteCount, :final contentType) =>
    'exit 0; stdout saved as a built file of $byteCount bytes, '
        '${contentType.value}, sha256 $file; stderr not kept',
  TextWindowRead(:final window, :final release) =>
    'exit 0; $release answered with code points ${window.start} to '
        '${window.end} of ${window.total}'
        '${window.isLast ? ', the end' : '; the rest starts at ${window.end}'}'
        '; stderr not kept\n--- text ---\n${window.text}',
  ProgramRefused(:final reason, :final line, :final release) =>
    'refused by $release: $reason'
        '${line == null ? '' : ', at line $line of its input'}'
        '; exited non-zero; output not kept',
};

/// Said of a run whose stdout went to a built file or a text window, when it
/// didn't end with that answer: the driver withholds both streams then.
const _noAnswerAccepted =
    'no answer was accepted (none, malformed, or over its limit), and its '
    'output was not kept';

/// [output]'s streams for the model, after how the run ended; whichever was
/// empty, said so.
String _streamsForModel(({String stdout, String stderr}) output) {
  final (:stdout, :stderr) = output;
  final anyOut = stdout.trim().isNotEmpty;
  final anyErr = stderr.trim().isNotEmpty;
  if (!anyOut && !anyErr) return ' (no output)';
  return '${anyOut ? '\n--- stdout ---\n${stdout.trimRight()}' : ''}'
      '${anyErr ? '\n--- stderr ---\n${stderr.trimRight()}' : ''}';
}

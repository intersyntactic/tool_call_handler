import 'package:is_action_vocabulary/is_action_vocabulary.dart';
import 'package:is_file_request_vocabulary/is_file_request_vocabulary.dart';
import 'package:is_outcome_vocabulary/is_outcome_vocabulary.dart';
import 'package:is_relative_path_vocabulary/is_relative_path_vocabulary.dart';
import 'package:is_tool_call_handler/is_tool_call_handler.dart';
import 'package:is_tool_definition_vocabulary/is_tool_definition_vocabulary.dart';
import 'package:test/test.dart';

import '../example/is_tool_call_handler_example.dart';

/// Answers each case of action with its outcome in [outcomes].
final class _Answers implements CarriesOutActions {
  _Answers(this.outcomes);

  final Map<ActionCase, Outcome<Object>> outcomes;

  @override
  Future<Outcome<O>> carryOut<O extends Object>(Action<O> action) async =>
      switch (outcomes[action.actionCase]) {
        final Outcome<O> answer => answer,
        _ => throw StateError('no answer for ${action.actionCase.wire}'),
      };
}

const _mayBeDone =
    'Part of this call may already have been done. Check what was done before '
    'trying again.';

final _fileInput = JsonObject.of({'path': 'a.dart', 'text': ''});

Future<ToolResponse> _writeThenRun(Map<ActionCase, Outcome<Object>> outcomes) =>
    writeAndFormatReply(_fileInput, _Answers(outcomes));

/// A tool whose one action is a read.
final _readIt =
    ToolSpec<String, String>(
      name: ToolName.of('read_it'),
      description: 'Reads a file.',
      input: Input.field(Field(VouchedText.constant('path'), Schema.string())),
      output: Output((text) => text),
    ).handledBy(
      (path) => NeedsAction.outputOf(
        ReadAction(RelativePath(path)),
        then: (_) => const Done('read'),
      ),
    );

void main() {
  test('an action that never ran after one that did says part may be done, '
      'and what would fix it', () async {
    final response = await _writeThenRun({
      ActionCase.write: const Ran<Wrote>(Wrote(replaced: false)),
      ActionCase.run: const NothingRan(
        'busy',
        whatWouldFixIt: WhatWouldFixIt.wait,
      ),
    });
    expect(response.isError, isTrue);
    expect(response.forModel, 'busy\nWhat would fix it: waiting.\n$_mayBeDone');
  });

  test('a change that stopped partway says part may be done', () async {
    final response = await _writeThenRun({
      ActionCase.write: const StoppedPartway<Wrote>(
        why: 'disk full',
        done: null,
      ),
    });
    expect(response.forModel, 'stopped partway: disk full\n$_mayBeDone');
  });

  test('a first action that never ran says nothing was done', () async {
    final response = await _writeThenRun({
      ActionCase.write: const NothingRan('denied'),
    });
    expect(response.forModel, 'denied');
  });

  test('a read that stopped partway does not warn of a change', () async {
    final response = await _readIt.reply(
      JsonObject.of({'path': 'a'}),
      _Answers({
        ActionCase.read: const StoppedPartway<ReadResult>(
          why: 'timed out',
          done: null,
        ),
      }),
    );
    expect(response.isError, isTrue);
    expect(response.forModel, 'stopped partway: timed out');
  });
}

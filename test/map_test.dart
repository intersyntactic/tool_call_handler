import 'package:is_action_vocabulary/is_action_vocabulary.dart';
import 'package:is_file_request_vocabulary/is_file_request_vocabulary.dart';
import 'package:is_outcome_vocabulary/is_outcome_vocabulary.dart';
import 'package:is_relative_path_vocabulary/is_relative_path_vocabulary.dart';
import 'package:is_tool_call_handler/is_tool_call_handler.dart';
import 'package:test/test.dart';

/// Answers every write as a new file, and keeps the case of each action
/// carried out.
final class _Carrier implements CarriesOutActions {
  final carriedOut = <ActionCase>[];

  @override
  Future<Outcome<O>> carryOut<O extends Object>(Action<O> action) async {
    carriedOut.add(action.actionCase);
    return switch (const Ran(Wrote(replaced: false))) {
      final Outcome<O> wrote when action is WriteAction => wrote,
      _ => NothingRan('not a write: ${action.actionCase.wire}'),
    };
  }
}

void main() {
  test('map carries out nothing, and applies its function once the action '
      'answers', () async {
    final carrier = _Carrier();
    var applied = 0;

    Result<String> result =
        NeedsAction.outputOf(
          WriteAction(FileText(RelativePath('notes.txt'), 'hi')),
          then: (wrote) => Done(wrote),
        ).map((wrote) {
          applied++;
          return wrote.replaced ? 'replaced' : 'created';
        });

    expect(result, isA<NeedsAction<String>>());
    expect(applied, 0);
    expect(carrier.carriedOut, isEmpty);

    while (result is NeedsAction<String>) {
      result = await result.next(carrier);
    }

    expect(
      result,
      isA<Done<String>>().having((d) => d.value, 'value', 'created'),
    );
    expect(applied, 1);
    expect(carrier.carriedOut, [ActionCase.write]);
  });

  test('a failure maps to itself', () {
    const failed = Failed('no');
    expect(identical(failed.map((Never answer) => 'unused'), failed), isTrue);
  });

  test('outputOf fails the tool unless the action ran to the end', () async {
    Future<Result<String>> after(Outcome<Wrote> outcome) =>
        NeedsAction.outputOf(
          WriteAction(FileText(RelativePath('a'), '')),
          then: (_) => const Done('ok'),
        ).next(_Answering(outcome));
    expect(await after(const Ran(Wrote(replaced: true))), isA<Done<String>>());
    const wait = 'What would fix it: time alone; nothing needs to change.';
    const changeSetup =
        'What would fix it: a change to the setup it ran under, such as a '
        'key or a permission.';
    const changeRequest =
        'What would fix it: a different request; the same one would fail the '
        'same way.';
    const maybeDone =
        'Some of it may already be done, so do not simply repeat it.';
    for (final (fix, line) in [
      (null, ''),
      (WhatWouldFixIt.wait, '\n$wait'),
      (WhatWouldFixIt.changeSetup, '\n$changeSetup'),
      (WhatWouldFixIt.changeRequest, '\n$changeRequest'),
    ]) {
      expect(
        await after(NothingRan('denied', whatWouldFixIt: fix)),
        isA<Failed>().having((f) => f.why, 'why', 'denied$line'),
      );
      for (final done in [null, const Wrote(replaced: true)]) {
        expect(
          await after(
            StoppedPartway(why: 'disk full', done: done, whatWouldFixIt: fix),
          ),
          isA<Failed>().having(
            (f) => f.why,
            'why',
            'stopped partway: disk full$line\n$maybeDone',
          ),
        );
      }
    }
  });

  test('outcomeOf gives the continuation every outcome', () async {
    Future<Result<String>> after(Outcome<Wrote> outcome) =>
        NeedsAction.outcomeOf(
          WriteAction(FileText(RelativePath('a'), '')),
          then: (outcome) => Done(switch (outcome) {
            Ran() => 'ran',
            NothingRan() => 'nothing ran',
            StoppedPartway() => 'stopped partway',
          }),
        ).next(_Answering(outcome));
    for (final (outcome, said) in <(Outcome<Wrote>, String)>[
      (const Ran(Wrote(replaced: true)), 'ran'),
      (const NothingRan('denied'), 'nothing ran'),
      (const StoppedPartway(why: 'disk full', done: null), 'stopped partway'),
    ]) {
      expect(
        await after(outcome),
        isA<Done<String>>().having((d) => d.value, 'value', said),
      );
    }
  });
}

/// Answers the one write carried out with [outcome].
final class _Answering implements CarriesOutActions {
  _Answering(this.outcome);

  final Outcome<Wrote> outcome;

  @override
  Future<Outcome<O>> carryOut<O extends Object>(Action<O> action) async =>
      switch (outcome) {
        final Outcome<O> answer => answer,
        _ => throw StateError('not a write: ${action.actionCase.wire}'),
      };
}

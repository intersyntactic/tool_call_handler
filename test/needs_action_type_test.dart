import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:test/test.dart';

/// The diagnostics analysis gives [body], written inside `main` of a file
/// that imports this package and the vocabularies its actions take.
///
/// The file sits in the package's `.dart_tool`, so it resolves with the
/// package's own dependencies.
Future<List<Diagnostic>> _diagnosticsOf(String body) async {
  final folder = Directory('.dart_tool/needs_action_type_test')
    ..createSync(recursive: true);
  final file = File('${folder.absolute.path}/probe.dart')
    ..writeAsStringSync('''
import 'package:is_agent_loop_entries/is_agent_loop_entries.dart';
import 'package:is_file_request_vocabulary/is_file_request_vocabulary.dart';
import 'package:is_outcome_vocabulary/is_outcome_vocabulary.dart';
import 'package:is_relative_path_vocabulary/is_relative_path_vocabulary.dart';
import 'package:is_tool_call_handler/is_tool_call_handler.dart';

void main() {
  final write = WriteAction(FileText(RelativePath('a'), ''));
  $body
}
''');
  try {
    final path = file.absolute.path;
    final context = AnalysisContextCollection(includedPaths: [path])
        .contextFor(path);
    final result = await context.currentSession.getErrors(path);
    return switch (result) {
      ErrorsResult(:final diagnostics) => diagnostics,
      _ => throw StateError('$path was not analysed: $result'),
    };
  } finally {
    folder.deleteSync(recursive: true);
  }
}

void main() {
  test(
    'a continuation taking the action\'s own output type compiles',
    () async {
      for (final call in [
        'NeedsAction.outputOf(write, then: (Wrote wrote) => Done(wrote));',
        'NeedsAction.outcomeOf(write, '
            'then: (Outcome<Wrote> outcome) => Done(outcome));',
        '(null as CarriesOutActions?)!.carryOut(write);',
      ]) {
        final diagnostics = await _diagnosticsOf(call);
        expect(
          [
            for (final d in diagnostics)
              if (d.severity == Severity.error) d.message,
          ],
          isEmpty,
          reason: call,
        );
      }
    },
  );

  test('a continuation taking another type does not compile: its type comes '
      'from the action', () async {
    for (final call in [
      'NeedsAction.outputOf(write, then: (String text) => Done(text));',
      'NeedsAction.outcomeOf(write, '
          'then: (Outcome<String> outcome) => Done(outcome));',
    ]) {
      final diagnostics = await _diagnosticsOf(call);
      expect(
        diagnostics.map((d) => d.diagnosticCode.lowerCaseName),
        contains('argument_type_not_assignable'),
        reason: call,
      );
    }
  });
}

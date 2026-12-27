import 'package:is_action_vocabulary/is_action_vocabulary.dart';
import 'package:is_file_request_vocabulary/is_file_request_vocabulary.dart';
import 'package:is_program_request_vocabulary/is_program_request_vocabulary.dart';
import 'package:is_tool_call_handler/is_tool_call_handler.dart';

/// The README's example, as a function so analysis compiles it.
///
/// The body between the markers is the README's ```dart block, line for
/// line; test/readme_example_test.dart holds the two together.
Future<Result<RunResult>> writeAndFormat(
  FileText file,
  CarriesOutActions carrier,
) async {
  // readme-example-start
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
  // readme-example-end
  return result;
}

import 'package:is_action_vocabulary/is_action_vocabulary.dart';
import 'package:is_file_request_vocabulary/is_file_request_vocabulary.dart';
import 'package:is_program_request_vocabulary/is_program_request_vocabulary.dart';
import 'package:is_relative_path_vocabulary/is_relative_path_vocabulary.dart';
import 'package:is_tool_call_handler/is_tool_call_handler.dart';
import 'package:is_tool_definition_vocabulary/is_tool_definition_vocabulary.dart';

/// The README's example, as a function so analysis compiles it.
///
/// The body between the markers is the README's ```dart block, line for
/// line; test/readme_example_test.dart holds the two together.
Future<ToolResponse> writeAndFormatReply(
  JsonObject input,
  CarriesOutActions carrier,
) async {
  // readme-example-start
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
  // readme-example-end
  return response;
}

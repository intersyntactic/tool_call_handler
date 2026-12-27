import 'dart:typed_data';

import 'package:is_content_id/is_content_id.dart';
import 'package:is_program_request_vocabulary/is_program_request_vocabulary.dart'
    hide Output;
import 'package:is_tool_call_handler/is_tool_call_handler.dart';
import 'package:test/test.dart';

void main() {
  String told(RunResult result) => runResultOutput.forModel(result);
  final release = ProgramRelease.parse('docx_text', '1.2.0')!;

  group('a run that ended with its streams', () {
    test('shows both streams after its exit code', () {
      expect(
        told(const Exited(1, output: (stdout: 'partial\n', stderr: 'warn\n'))),
        'exit 1\n--- stdout ---\npartial\n--- stderr ---\nwarn',
      );
    });

    test('says when it printed nothing', () {
      expect(
        told(const Exited(0, output: (stdout: '', stderr: ' \n'))),
        'exit 0 (no output)',
      );
    });

    test('a killed run says why, and that it has no exit code', () {
      expect(
        told(const Killed('timed out', output: (stdout: '', stderr: 'x'))),
        'killed: timed out; no exit code\n--- stderr ---\nx',
      );
    });
  });

  group('output that was not kept', () {
    test('is said to be not kept, not shown as empty', () {
      expect(
        told(const Exited(2, output: null)),
        'exit 2; no answer was accepted (none, malformed, or over its '
        'limit), and its output was not kept',
      );
      expect(
        told(const Killed('timed out', output: null)),
        'killed: timed out; no exit code; no answer was accepted (none, '
        'malformed, or over its limit), and its output was not kept',
      );
    });

    test('an exit 0 without the answer does not read as success', () {
      expect(
        told(const Exited(0, output: null)),
        startsWith('exit 0; no answer was accepted'),
      );
    });
  });

  test('a built file is told by its size, type and hash, never its bytes', () {
    final file = ObjectId.of(Uint8List.fromList([1, 2, 3]));
    final docx = MediaType.parse(
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    )!;
    final saved = told(BuiltFileSaved(file, byteCount: 3, contentType: docx));
    expect(
      saved,
      'exit 0; stdout saved as a built file of 3 bytes, '
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
      ', sha256 $file; stderr not kept',
    );
    expect('$file', matches(RegExp(r'^[0-9a-f]{64}$')));
  });

  group('a text window', () {
    test('says where it sits in the text, and that more follows', () {
      final window = TextWindow.parse(
        text: 'Hello',
        start: 0,
        end: 5,
        total: 12,
      )!;
      expect(
        told(TextWindowRead(window, release: release)),
        'exit 0; docx_text 1.2.0 answered with code points 0 to 5 of 12; '
        'the rest starts at 5; stderr not kept\n--- text ---\nHello',
      );
    });

    test('says when it is the end', () {
      final window = TextWindow.parse(
        text: 'world!!',
        start: 5,
        end: 12,
        total: 12,
      )!;
      expect(
        told(TextWindowRead(window, release: release)),
        'exit 0; docx_text 1.2.0 answered with code points 5 to 12 of 12, '
        'the end; stderr not kept\n--- text ---\nworld!!',
      );
    });
  });

  group('a refusal', () {
    final reason = RefusalIdentifier.parse('notWordDocument')!;

    test('names the reason, the release and the line', () {
      expect(
        told(ProgramRefused(reason, line: 3, release: release)),
        'refused by docx_text 1.2.0: notWordDocument, at line 3 of its '
        'input; exited non-zero; output not kept',
      );
    });

    test('leaves out the line when it names none', () {
      expect(
        told(ProgramRefused(reason, line: null, release: release)),
        'refused by docx_text 1.2.0: notWordDocument; exited non-zero; '
        'output not kept',
      );
    });
  });
}

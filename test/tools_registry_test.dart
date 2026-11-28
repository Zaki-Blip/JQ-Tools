import 'package:flutter_test/flutter_test.dart';
import 'package:jq_tools/core/tools_registry.dart';

void main() {
  group('ToolsRegistry Unit Tests', () {
    test('contains remove_bg as first available tool', () {
      expect(ToolsRegistry.tools.isNotEmpty, isTrue);
      final first = ToolsRegistry.tools.first;
      expect(first.id, 'remove_bg');
      expect(first.isAvailable, isTrue);
      expect(first.route, '/remove-bg');
    });

    test('all tools have valid names and descriptions', () {
      for (final tool in ToolsRegistry.tools) {
        expect(tool.id.isNotEmpty, isTrue);
        expect(tool.name.isNotEmpty, isTrue);
        expect(tool.description.isNotEmpty, isTrue);
        expect(tool.route.startsWith('/'), isTrue);
      }
    });
  });
}

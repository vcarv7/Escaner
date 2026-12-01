import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/presentation/widgets/common/empty_state.dart';

void main() {
  group('EmptyState Widget', () {
    testWidgets('muestra título y subtítulo sin icono', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EmptyState(
              title: 'Title',
              subtitle: 'Subtitle',
            ),
          ),
        ),
      );

      expect(find.text('Title'), findsOneWidget);
      expect(find.text('Subtitle'), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('usa los tamaños grandes del rediseño', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: EmptyState(
              title: 'Sin resultados',
              subtitle: 'No hay escaneos para los filtros seleccionados',
            ),
          ),
        ),
      );

      final titulo = tester.widget<Text>(find.text('Sin resultados'));
      expect(titulo.style?.fontSize, 22);
      expect(titulo.style?.fontWeight, FontWeight.w700);

      final subtitulo = tester.widget<Text>(
        find.text('No hay escaneos para los filtros seleccionados'),
      );
      expect(subtitulo.style?.fontSize, 16);
    });
  });
}

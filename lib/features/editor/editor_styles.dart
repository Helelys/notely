import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';

/// Cor do texto do editor no tema claro (tom escuro e confortável).
const Color editorTextColorLight = Color(0xFF252525);

/// Cor do texto do editor no tema escuro (tom claro e confortável).
const Color editorTextColorDark = Color(0xFFE6E6E6);

/// Estilos padrão do editor derivados do tema atual.
///
/// Não usa `DefaultStyles.getInstance(context)` porque ele parte do
/// `DefaultTextStyle` herdado no ponto da chamada. Quando o editor é montado
/// acima do `Scaffold`, esse estilo é o fallback de erro do `WidgetsApp`
/// (texto vermelho). Aqui a paleta é montada explicitamente a partir do
/// [ThemeData], respeitando os temas claro e escuro sem cores fixas que
/// contrariem o tema.
DefaultStyles buildEditorDefaultStyles(BuildContext context) {
  final theme = Theme.of(context);
  final scheme = theme.colorScheme;
  final isDark = theme.brightness == Brightness.dark;
  final textColor = isDark ? editorTextColorDark : editorTextColorLight;
  final mutedColor = scheme.onSurfaceVariant;

  final baseStyle = (theme.textTheme.bodyLarge ?? const TextStyle()).copyWith(
    fontSize: 16,
    height: 1.35,
    color: textColor,
    decoration: TextDecoration.none,
  );
  const baseHorizontalSpacing = HorizontalSpacing(0, 0);
  const baseVerticalSpacing = VerticalSpacing(6, 0);
  final isCupertino = theme.platform == TargetPlatform.iOS ||
      theme.platform == TargetPlatform.macOS;
  final fontFamily = isCupertino ? 'Menlo' : 'Roboto Mono';

  DefaultTextBlockStyle headerStyle(double fontSize) => DefaultTextBlockStyle(
        baseStyle.copyWith(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          letterSpacing: -0.4,
          height: 1.15,
          color: textColor,
        ),
        baseHorizontalSpacing,
        baseVerticalSpacing,
        VerticalSpacing.zero,
        null,
      );

  final inlineCodeStyle = TextStyle(
    fontSize: 14,
    color: scheme.primary,
    fontFamily: fontFamily,
  );

  return DefaultStyles(
    h1: headerStyle(34),
    h2: headerStyle(30),
    h3: headerStyle(24),
    h4: headerStyle(20),
    h5: headerStyle(18),
    h6: headerStyle(16),
    paragraph: DefaultTextBlockStyle(
      baseStyle,
      baseHorizontalSpacing,
      VerticalSpacing.zero,
      VerticalSpacing.zero,
      null,
    ),
    lineHeightNormal: DefaultTextBlockStyle(
      baseStyle.copyWith(height: 1.15),
      baseHorizontalSpacing,
      VerticalSpacing.zero,
      VerticalSpacing.zero,
      null,
    ),
    lineHeightTight: DefaultTextBlockStyle(
      baseStyle.copyWith(height: 1.30),
      baseHorizontalSpacing,
      VerticalSpacing.zero,
      VerticalSpacing.zero,
      null,
    ),
    lineHeightOneAndHalf: DefaultTextBlockStyle(
      baseStyle.copyWith(height: 1.55),
      baseHorizontalSpacing,
      VerticalSpacing.zero,
      VerticalSpacing.zero,
      null,
    ),
    lineHeightDouble: DefaultTextBlockStyle(
      baseStyle.copyWith(height: 2),
      baseHorizontalSpacing,
      VerticalSpacing.zero,
      VerticalSpacing.zero,
      null,
    ),
    bold: const TextStyle(fontWeight: FontWeight.bold),
    subscript: const TextStyle(
      fontFeatures: [FontFeature.liningFigures(), FontFeature.subscripts()],
    ),
    superscript: const TextStyle(
      fontFeatures: [FontFeature.liningFigures(), FontFeature.superscripts()],
    ),
    italic: const TextStyle(fontStyle: FontStyle.italic),
    small: const TextStyle(fontSize: 12),
    underline: const TextStyle(decoration: TextDecoration.underline),
    strikeThrough: const TextStyle(decoration: TextDecoration.lineThrough),
    inlineCode: InlineCodeStyle(
      backgroundColor: scheme.surfaceContainerHighest,
      radius: const Radius.circular(3),
      style: inlineCodeStyle,
      header1: inlineCodeStyle.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w500,
      ),
      header2: inlineCodeStyle.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w500,
      ),
      header3: inlineCodeStyle.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w500,
      ),
    ),
    link: TextStyle(
      color: scheme.primary,
      decoration: TextDecoration.underline,
    ),
    color: textColor,
    placeHolder: DefaultTextBlockStyle(
      baseStyle.copyWith(color: mutedColor.withValues(alpha: 0.7)),
      baseHorizontalSpacing,
      VerticalSpacing.zero,
      VerticalSpacing.zero,
      null,
    ),
    lists: DefaultListBlockStyle(
      baseStyle,
      baseHorizontalSpacing,
      baseVerticalSpacing,
      const VerticalSpacing(0, 6),
      null,
      null,
    ),
    quote: DefaultTextBlockStyle(
      baseStyle.copyWith(color: textColor.withValues(alpha: 0.8)),
      baseHorizontalSpacing,
      baseVerticalSpacing,
      const VerticalSpacing(6, 2),
      BoxDecoration(
        border: Border(
          left: BorderSide(width: 4, color: scheme.outlineVariant),
        ),
      ),
    ),
    code: DefaultTextBlockStyle(
      TextStyle(
        color: textColor,
        fontFamily: fontFamily,
        fontSize: 13,
        height: 1.15,
      ),
      baseHorizontalSpacing,
      baseVerticalSpacing,
      VerticalSpacing.zero,
      BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(4),
      ),
    ),
    indent: DefaultTextBlockStyle(
      baseStyle,
      baseHorizontalSpacing,
      baseVerticalSpacing,
      const VerticalSpacing(0, 6),
      null,
    ),
    align: DefaultTextBlockStyle(
      baseStyle,
      baseHorizontalSpacing,
      VerticalSpacing.zero,
      VerticalSpacing.zero,
      null,
    ),
    leading: DefaultTextBlockStyle(
      baseStyle,
      baseHorizontalSpacing,
      VerticalSpacing.zero,
      VerticalSpacing.zero,
      null,
    ),
    sizeSmall: const TextStyle(fontSize: 10),
    sizeLarge: const TextStyle(fontSize: 18),
    sizeHuge: const TextStyle(fontSize: 22),
  );
}

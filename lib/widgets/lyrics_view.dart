import 'package:flutter/material.dart';

import '../theme.dart';

/// Lirik asli per baris (besar), dengan baris romanisasi berwarna aksen tepat di bawahnya.
class LyricsView extends StatelessWidget {
  final List<String> lines;
  final List<String?>? romanized;
  final bool showRoman;
  final double fontSize;
  final bool centered;
  final bool selectable;

  const LyricsView({
    super.key,
    required this.lines,
    this.romanized,
    this.showRoman = true,
    this.fontSize = 21,
    this.centered = false,
    this.selectable = true,
  });

  Widget _text(String s, TextStyle style) {
    final align = centered ? TextAlign.center : TextAlign.start;
    return selectable
        ? SelectableText(s, style: style, textAlign: align)
        : Text(s, style: style, textAlign: align);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < lines.length; i++)
          if (lines[i].trim().isEmpty)
            SizedBox(height: fontSize * 0.9)
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment:
                    centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                children: [
                  _text(lines[i], display(fontSize, weight: FontWeight.w600, height: 1.3)),
                  if (showRoman &&
                      romanized != null &&
                      i < romanized!.length &&
                      romanized![i] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: _text(
                        romanized![i]!,
                        TextStyle(
                          fontSize: fontSize * 0.68,
                          color: AppColors.accent,
                          height: 1.3,
                        ),
                      ),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

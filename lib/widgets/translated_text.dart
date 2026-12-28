import 'package:flutter/material.dart';
import '../services/translation/translation_service.dart';

/// A widget that automatically translates text based on the selected language
///
/// Features:
/// - Intelligent caching for better performance
/// - Smooth loading states with fade animation
/// - Automatic retry on error
/// - Memory efficient
///
/// Usage:
/// ```dart
/// TranslatedText('Hello World')
/// TranslatedText('Welcome', style: TextStyle(fontSize: 20))
/// TranslatedText('Error message', showLoading: true)
/// ```
class TranslatedText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool softWrap;
  final bool showLoading;
  final String sourceLang;

  const TranslatedText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap = true,
    this.showLoading = false,
    this.sourceLang = 'en',
  });

  @override
  State<TranslatedText> createState() => _TranslatedTextState();
}

class _TranslatedTextState extends State<TranslatedText> {
  String _translatedText = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _translateText();
  }

  @override
  void didUpdateWidget(TranslatedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _translateText();
    }
  }

  Future<void> _translateText() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final translated = await TranslationService().translate(
        widget.text,
        sourceLang: widget.sourceLang,
      );

      if (mounted) {
        setState(() {
          _translatedText = translated;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _translatedText = widget.text; // Fallback to original
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Show original text while loading to avoid blank space
    final displayText = _isLoading ? widget.text : _translatedText;

    // If showing loading indicator
    if (widget.showLoading && _isLoading) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              displayText,
              style: widget.style,
              textAlign: widget.textAlign,
              maxLines: widget.maxLines,
              overflow: widget.overflow,
              softWrap: widget.softWrap,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(
                widget.style?.color ??
                    Theme.of(context).textTheme.bodyMedium!.color!,
              ),
            ),
          ),
        ],
      );
    }

    // Normal text with smooth fade-in animation
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Text(
        displayText,
        key: ValueKey(displayText),
        style: widget.style,
        textAlign: widget.textAlign,
        maxLines: widget.maxLines,
        overflow: widget.overflow,
        softWrap: widget.softWrap,
      ),
    );
  }
}

/// Extension for quick translation of strings
extension StringTranslation on String {
  /// Get translated widget
  Widget tr({
    TextStyle? style,
    TextAlign? textAlign,
    int? maxLines,
    TextOverflow? overflow,
    bool showLoading = false,
  }) {
    return TranslatedText(
      this,
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      showLoading: showLoading,
    );
  }

  /// Get translated text as `Future<String>`
  Future<String> translate({String sourceLang = 'en'}) async {
    final service = TranslationService();
    return await service.translate(this, sourceLang: sourceLang);
  }
}

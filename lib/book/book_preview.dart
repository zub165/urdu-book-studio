import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants.dart';
import '../core/text_direction.dart';
import '../models/book.dart';

final Map<String, Uint8List?> _decodedImages = {};

// Decoding once per payload keeps the same bytes instance across rebuilds, so
// Image.memory reuses its cached frame instead of flickering while typing.
Uint8List? _decodeImage(String base64) {
  if (_decodedImages.containsKey(base64)) return _decodedImages[base64];
  Uint8List? bytes;
  try {
    bytes = base64Decode(base64);
  } catch (_) {}
  if (_decodedImages.length > 64) _decodedImages.clear();
  return _decodedImages[base64] = bytes;
}

Widget mediaPreview(Block block, {double maxHeight = 320}) {
  final media = block.media;
  if (media == null) return const SizedBox.shrink();
  final caption = block.text.trim();

  if (media.isImage) {
    final source = media.imageSource;
    Widget image;
    if (media.base64 != null && media.base64!.isNotEmpty) {
      final bytes = _decodeImage(media.base64!);
      image = bytes == null
          ? const Icon(Icons.broken_image, size: 48)
          : Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true);
    } else if (source != null && source.startsWith('http')) {
      image = Image.network(
        source,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 48),
      );
    } else {
      image = const Icon(Icons.broken_image, size: 48);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Container(
            alignment: Alignment.center,
            color: Colors.black.withValues(alpha: 0.04),
            child: image,
          ),
        ),
        if (caption.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              caption,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
            ),
          ),
      ],
    );
  }

  if (media.isAudio) {
    return _AudioCard(media: media, caption: caption);
  }

  final url = media.url ?? '';
  return Card(
    child: ListTile(
      leading: const Icon(Icons.play_circle_fill),
      title: Text(caption.isEmpty ? 'Video' : caption),
      subtitle: Text(url, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: IconButton(
        tooltip: 'Copy video link',
        icon: const Icon(Icons.copy),
        onPressed: url.isEmpty
            ? null
            : () => Clipboard.setData(ClipboardData(text: url)),
      ),
    ),
  );
}

class _AudioCard extends StatefulWidget {
  final BlockMedia media;
  final String caption;

  const _AudioCard({required this.media, required this.caption});

  @override
  State<_AudioCard> createState() => _AudioCardState();
}

class _AudioCardState extends State<_AudioCard> {
  final AudioPlayer _player = AudioPlayer();
  PlayerState _state = PlayerState.stopped;

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _state = state);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_state == PlayerState.playing) {
      await _player.pause();
      return;
    }
    try {
      if (widget.media.base64 != null && widget.media.base64!.isNotEmpty) {
        await _player.play(
          BytesSource(
            base64Decode(widget.media.base64!),
            mimeType: widget.media.mimeType ?? 'audio/mpeg',
          ),
        );
      } else if (widget.media.url != null && widget.media.url!.isNotEmpty) {
        await _player.play(
          UrlSource(widget.media.url!, mimeType: widget.media.mimeType),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Audio could not be played: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.caption.isEmpty
        ? (widget.media.fileName ?? 'Audio')
        : widget.caption;
    final detail = widget.media.url ?? widget.media.fileName ?? 'Audio clip';
    final playing = _state == PlayerState.playing;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.audiotrack),
        title: Text(label),
        subtitle: Text(detail, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: playing ? 'Pause audio' : 'Play audio',
              icon: Icon(playing ? Icons.pause_circle : Icons.play_circle_fill),
              onPressed: _toggle,
            ),
            IconButton(
              tooltip: 'Stop audio',
              icon: const Icon(Icons.stop_circle_outlined),
              onPressed: _state == PlayerState.stopped
                  ? null
                  : () async => _player.stop(),
            ),
          ],
        ),
      ),
    );
  }
}

Widget previewBlock(
  BuildContext context,
  Block block,
  String languageCode, {
  BookTemplate? template,
}) {
  if (block.media != null) {
    return Padding(
      padding: EdgeInsets.only(
        top: block.paragraphSpacing / 2,
        bottom: block.paragraphSpacing / 2,
      ),
      child: mediaPreview(block),
    );
  }
  final rtl = block.resolvedRtl(languageCode);
  final style = block.style;
  final heading = switch (block.type) {
    BlockType.heading1 => true,
    BlockType.heading2 => true,
    BlockType.heading3 => true,
    _ => false,
  };
  final size = switch (block.type) {
    BlockType.heading1 => style.fontSize + 6,
    BlockType.heading2 => style.fontSize + 4,
    BlockType.heading3 => style.fontSize + 2,
    _ => style.fontSize,
  };
  final defaultColor = template != null ? Color(template.text) : null;
  final color = style.color == 0xFF000000 && defaultColor != null
      ? defaultColor
      : resolvedTextColor(context, style.color);
  final spacing = block.paragraphSpacing;
  return Padding(
    padding: EdgeInsets.only(top: heading ? spacing + 4 : spacing / 2, bottom: heading ? spacing : spacing / 2),
    child: Text(
      block.text.isEmpty ? ' ' : block.text,
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      textAlign: switch (block.alignment.resolved(rtl)) {
        BlockAlignment.left => TextAlign.left,
        BlockAlignment.center => TextAlign.center,
        BlockAlignment.right => TextAlign.right,
        BlockAlignment.justify => TextAlign.justify,
        BlockAlignment.start => TextAlign.start,
        BlockAlignment.end => TextAlign.end,
      },
      style: TextStyle(
        fontFamily: style.fontFamily.isNotEmpty
            ? style.fontFamily
            : (heading ? template?.headingFont : template?.bodyFont),
        fontSize: size,
        height: style.lineHeight,
        letterSpacing: style.letterSpacing,
        color: color,
        fontWeight: heading || style.bold ? FontWeight.bold : FontWeight.normal,
        fontStyle: block.type == BlockType.quote || style.italic
            ? FontStyle.italic
            : FontStyle.normal,
        decoration: style.underline ? TextDecoration.underline : null,
      ),
    ),
  );
}

class ChapterPreview extends StatelessWidget {
  final Chapter chapter;
  final String languageCode;
  final BookTemplate? template;
  final String? titleOverride;

  const ChapterPreview({
    super.key,
    required this.chapter,
    required this.languageCode,
    this.template,
    this.titleOverride,
  });

  @override
  Widget build(BuildContext context) {
    final tpl = template ?? bookTemplateById('classic');
    return Directionality(
      textDirection:
          isRtlLanguage(languageCode) ? TextDirection.rtl : TextDirection.ltr,
      child: ColoredBox(
        color: Color(tpl.background),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Card(
                  color: Color(tpl.surface),
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          titleOverride ?? chapter.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                            color: Color(tpl.text),
                            fontFamily: tpl.headingFont,
                          ),
                        ),
                        Divider(height: 32, color: Color(tpl.accent).withValues(alpha: 0.35)),
                        for (final block in chapter.blocks)
                          previewBlock(context, block, languageCode, template: tpl),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class BookPreview extends StatelessWidget {
  final Book book;

  const BookPreview({super.key, required this.book});

  @override
  Widget build(BuildContext context) {
    final tpl = bookTemplateById(book.templateId);
    final rtl = book.isRtl;
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: ColoredBox(
        color: Color(tpl.background),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                for (final chapter in book.allChapters) ...[
                  Card(
                    color: Color(tpl.surface),
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            displayChapterTitle(book, chapter,
                                index: book.allChapters.indexOf(chapter)),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Color(tpl.text),
                              fontFamily: tpl.headingFont,
                            ),
                          ),
                          Divider(height: 28, color: Color(tpl.accent).withValues(alpha: 0.35)),
                          for (final block in chapter.blocks)
                            previewBlock(context, block, book.languageCode, template: tpl),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

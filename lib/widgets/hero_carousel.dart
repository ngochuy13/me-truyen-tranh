import 'dart:async';

import 'package:flutter/material.dart';

import '../models/manga.dart';
import '../theme/tokens.dart';
import 'manga_cover.dart';

/// Carousel hero đầu trang Home: quét ngang các truyện đầu, hàng chấm chỉ mục,
/// tự động chuyển trang (banner quay). Bấm card mở chi tiết truyện.
class HeroCarousel extends StatefulWidget {
  final List<Manga> manga;
  final ValueChanged<Manga> onTap;
  const HeroCarousel({super.key, required this.manga, required this.onTap});

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  final _controller = PageController(viewportFraction: 0.92);

  /// Để PageView điều khiển dot active ở widget con [_HeroDots] mà không phải
  /// setState lại cả subtree PageView (nơi đang dựng nhiều _HeroCard) mỗi lần
  /// vuốt — chỉ mình hàng dot được rebuild.
  final _dotsKey = GlobalKey<_HeroDotsState>();

  Timer? _autoTimer;

  /// Tự chuyển trang cho carousel ("banner quay") để hero đỡ tĩnh và lộ nhiều
  /// truyện hơn. Tạm dừng khi người dùng rê/tuýt để không tranh với tay họ — chỉ
  /// quay trở lại ở lần vuốt kế tiếp qua onPageChanged.
  bool _paused = false;

  /// Chỉ tự chuyển khi có trên 1 trang; một bìa thì quay làm gì.
  bool get _canAuto => widget.manga.length > 1;

  void _restartTimer() {
    _autoTimer?.cancel();
    if (!_canAuto) return;
    _autoTimer = Timer(const Duration(seconds: 5), _autoAdvance);
  }

  Future<void> _autoAdvance() async {
    if (!mounted || _paused || !_canAuto) return;
    final next = (_controller.page?.round() ?? 0) + 1;
    await _controller.animateToPage(
      next % widget.manga.length,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  /// Người dùng bắt tay vào: tạm dừng auto (họ đang tự lật). Vuốt xong
  /// (onPageChanged) sẽ nối lại chu kỳ.
  void _handleInteraction(ScrollStartNotification n) {
    if (n.dragDetails == null) return; // chỉ khi do người dùng kéo/rê
    _paused = true;
    _autoTimer?.cancel();
  }

  @override
  void initState() {
    super.initState();
    _restartTimer();
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.manga.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        const SizedBox(height: 8),
        SizedBox(
          height: 176,
          // NotificationListener bắt lúc người dùng bắt đầu rê/nhấc tay để tạm
          // dừng auto; ScrollUpdateCollection không thể thiếu cho chu kỳ liền mạch.
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n is ScrollStartNotification) _handleInteraction(n);
              return false;
            },
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.manga.length,
              // Mỗi lần dừng hẳn ở một trang -> nối lại chu kỳ 5s (cũng chạy khi
              // auto vừa lật xong, nên quay liên tục cho tới khi người dùng chạm).
              onPageChanged: (i) {
                _paused = false;
                _restartTimer();
                _dotsKey.currentState?._setIndex(i);
              },
              itemBuilder: (context, i) {
                final m = widget.manga[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: _HeroCard(manga: m, onTap: () => widget.onTap(m)),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        _HeroDots(key: _dotsKey, count: widget.manga.length),
      ],
    );
  }
}

/// Hàng chấm trạng thái của hero — giữ riêng state active (đúng index) để vuốt
/// carousel chỉ rebuild hàng chấm, không kéo theo PageView đang dựng card nặng.
class _HeroDots extends StatefulWidget {
  final int count;
  const _HeroDots({super.key, required this.count});

  @override
  State<_HeroDots> createState() => _HeroDotsState();
}

class _HeroDotsState extends State<_HeroDots> {
  int _index = 0;

  void _setIndex(int i) {
    if (i != _index) setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      // Hàng chấm chỉ là trang trí — không để TalkBack đọc từng chấm.
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < widget.count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == _index ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == _index ? scheme.primary : scheme.outlineVariant,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  final Manga manga;
  final VoidCallback onTap;
  const _HeroCard({required this.manga, required this.onTap});

  /// Tác giả nối bằng dấu · (danh sách có thể rỗng).
  String get _authorsLabel => manga.authors.join(' · ');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      // Gộp toàn thẻ thành một mục bấm được loại "mở truyện <tên>". Không để
      // TalkBack đọc rời rạc từng dòng chữ/gradient trên ảnh.
      button: true,
      label: 'Mở truyện ${manga.title}',
      hint: 'Xem chi tiết và đọc',
      excludeSemantics: true,
      child: Material(
        color: scheme.surfaceContainerHigh,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppControl.cardRadius),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              MangaCover(
                url: manga.coverUrl,
                width: double.infinity,
                height: double.infinity,
                radius: 0,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0xE6000000), Color(0x33000000)],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      // Dùng onPrimary thay hardcode trắng: primary có thể sáng
                      // trong dark theme -> chữ trắng tụt tương phản.
                      child: Text(
                        'Nổi bật',
                        style: TextStyle(
                          color: scheme.onPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      manga.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _metaLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Nhãn chương mới nhất, tránh "Chương Chương": nguồn scrape trả
  /// [latestChapter] đã kèm sẵn "Chương", nguồn REST (MangaDex) chỉ trả số trần
  /// — nối tiền tố vô điều kiện thì lặp chữ. Mirror `Chapter.label`.
  String? get _chapterLabel {
    final t = manga.latestChapter?.trim() ?? '';
    if (t.isEmpty) return null;
    final lower = t.toLowerCase();
    if (lower.startsWith('chương') || lower.startsWith('chapter')) return t;
    return 'Chương $t';
  }

  /// Dòng meta: tác giả · chương mới nhất (rỗng thì chỉ ghi tác giả).
  String get _metaLabel {
    final parts = [if (_authorsLabel.isNotEmpty) _authorsLabel, ?_chapterLabel];
    return parts.join(' · ');
  }
}

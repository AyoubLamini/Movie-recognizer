import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api_service.dart';

class WatchlistPage extends StatefulWidget {
  const WatchlistPage({super.key});

  @override
  State<WatchlistPage> createState() => WatchlistPageState();
}

class WatchlistPageState extends State<WatchlistPage> {
  bool _isLoading = true;
  String? _error;
  List<WatchlistItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Public so other pages can trigger a refresh (e.g. after adding an item).
  Future<void> refresh() => _load();

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final items = await ApiService.fetchWatchlist();
      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e'.replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _remove(WatchlistItem item) async {
    final previous = List<WatchlistItem>.from(_items);
    setState(() {
      _items.removeWhere((e) => e.imdbID == item.imdbID);
    });
    try {
      await ApiService.removeFromWatchlist(item.imdbID);
    } catch (e) {
      if (!mounted) return;
      setState(() => _items = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to remove: ${'$e'.replaceAll('Exception: ', '')}')),
      );
    }
  }

  Future<void> _launchUrl(String url) async {
    if (url.isEmpty) return;
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _toggleWatched(WatchlistItem item) async {
    final index = _items.indexWhere((e) => e.imdbID == item.imdbID);
    if (index == -1) return;
    final previous = _items[index];
    setState(() => _items[index] = previous.copyWith(watched: !previous.watched));
    try {
      await ApiService.updateWatchlistItem(item.imdbID, watched: !previous.watched);
    } catch (e) {
      if (!mounted) return;
      setState(() => _items[index] = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update: ${'$e'.replaceAll('Exception: ', '')}')),
      );
    }
  }

  Future<void> _setRating(WatchlistItem item, int? rating) async {
    final index = _items.indexWhere((e) => e.imdbID == item.imdbID);
    if (index == -1) return;
    final previous = _items[index];
    setState(() => _items[index] = previous.copyWith(rating: rating, clearRating: rating == null));
    try {
      await ApiService.updateWatchlistItem(item.imdbID, rating: rating, clearRating: rating == null);
    } catch (e) {
      if (!mounted) return;
      setState(() => _items[index] = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update rating: ${'$e'.replaceAll('Exception: ', '')}')),
      );
    }
  }

  Future<void> _openRatingPicker(WatchlistItem item) async {
    final selected = await showDialog<int?>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Rate "${item.title}"', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
        content: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(10, (i) {
            final value = i + 1;
            final isSelected = item.rating == value;
            return ChoiceChip(
              label: Text('$value'),
              selected: isSelected,
              selectedColor: const Color(0xFF2A52BE),
              labelStyle: TextStyle(color: isSelected ? Colors.white : const Color(0xFF0F172A), fontWeight: FontWeight.w600),
              onSelected: (_) => Navigator.pop(context, value),
            );
          }),
        ),
        actions: [
          if (item.rating != null)
            TextButton(
              onPressed: () => Navigator.pop(context, null),
              style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
              child: const Text('Clear rating'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context, item.rating),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (selected == item.rating) return;
    _setRating(item, selected);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('My Watchlist', style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 20)),
        centerTitle: true,
        backgroundColor: const Color(0xFF000080),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF2A52BE)));
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Color(0xFF94A3B8)),
              const SizedBox(height: 16),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(color: const Color(0xFF64748B), fontSize: 15),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _load,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2A52BE),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(color: Color(0xFFF1F5F9), shape: BoxShape.circle),
                child: const Icon(Icons.bookmark_border, size: 48, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 20),
              Text(
                'Your watchlist is empty',
                style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A)),
              ),
              const SizedBox(height: 8),
              Text(
                'Movies and series you save will show up here.',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(fontSize: 14, color: const Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: const Color(0xFF2A52BE),
      onRefresh: _load,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ScrollConfiguration(
            behavior: ScrollBehavior().copyWith(overscroll: false),
            child: ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 16),
              itemBuilder: (context, index) => _buildCard(_items[index]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(WatchlistItem item) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 15, offset: const Offset(0, 4)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: item.poster.isNotEmpty && item.poster != 'N/A'
                      ? Image.network(
                          item.poster,
                          width: 80,
                          height: 118,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => _posterPlaceholder(),
                        )
                      : _posterPlaceholder(),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.outfit(fontSize: 17, fontWeight: FontWeight.w700, color: const Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${item.year} • ${item.displayType}',
                        style: GoogleFonts.outfit(fontSize: 13, color: const Color(0xFF64748B), fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 8),
                      if (item.imdbRating.isNotEmpty && item.imdbRating != 'N/A')
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5C518),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${item.imdbRating} IMDb',
                            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Remove from watchlist',
                  icon: const Icon(Icons.delete_outline, color: Color(0xFF94A3B8)),
                  onPressed: () => _confirmRemove(item),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _buildWatchedToggle(item),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildRatingButton(item),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _launchUrl(item.trailerUrl),
                    icon: const Icon(Icons.play_circle_outline, size: 18),
                    label: const Text('Trailer', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _launchUrl(item.imdbUrl),
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('IMDb', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F172A),
                      side: const BorderSide(color: Color(0xFFE2E8F0)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWatchedToggle(WatchlistItem item) {
    final watched = item.watched;
    return OutlinedButton.icon(
      onPressed: () => _toggleWatched(item),
      icon: Icon(watched ? Icons.check_circle : Icons.check_circle_outline, size: 18),
      label: Text(
        watched ? 'Watched' : 'Mark watched',
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: watched ? const Color(0xFF16A34A) : const Color(0xFF64748B),
        side: BorderSide(color: watched ? const Color(0xFF16A34A) : const Color(0xFFE2E8F0)),
        padding: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildRatingButton(WatchlistItem item) {
    final rating = item.rating;
    return OutlinedButton.icon(
      onPressed: () => _openRatingPicker(item),
      icon: Icon(rating != null ? Icons.star : Icons.star_border, size: 18, color: rating != null ? const Color(0xFFF59E0B) : null),
      label: Text(
        rating != null ? '$rating/10' : 'Rate it',
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: rating != null ? const Color(0xFFB45309) : const Color(0xFF64748B),
        side: BorderSide(color: rating != null ? const Color(0xFFF59E0B) : const Color(0xFFE2E8F0)),
        padding: const EdgeInsets.symmetric(vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _posterPlaceholder() {    return Container(
      width: 80,
      height: 118,
      color: const Color(0xFFEFF6FF),
      child: const Icon(Icons.movie_creation_outlined, size: 28, color: Color(0xFF94A3B8)),
    );
  }

  void _confirmRemove(WatchlistItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Remove from Watchlist', style: GoogleFonts.outfit(fontWeight: FontWeight.w700)),
        content: Text('Remove "${item.title}" from your watchlist?', style: GoogleFonts.outfit()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _remove(item);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }
}

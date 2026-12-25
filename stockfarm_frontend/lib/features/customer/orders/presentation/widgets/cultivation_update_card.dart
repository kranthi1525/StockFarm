
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../models/order_tracking_model.dart';
import '../../services/order_service.dart';

class CultivationUpdateCard extends StatefulWidget {
  final int orderId;
  final OrderCultivationUpdate update;
  final OrderService service;

  const CultivationUpdateCard({
    super.key,
    required this.orderId,
    required this.update,
    required this.service,
  });

  @override
  State<CultivationUpdateCard> createState() =>
      _CultivationUpdateCardState();
}

class _CultivationUpdateCardState
    extends State<CultivationUpdateCard> {

  Future<Uint8List>? _imageFuture;

  static const primaryColor = Color(0xFF214D35);
  static const lightGreen = Color(0xFFE5EDDE);
  static const secondaryText = Color(0xFF737B74);

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(
    covariant CultivationUpdateCard oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.update.id != widget.update.id ||
        oldWidget.orderId != widget.orderId ||
        oldWidget.update.hasImage !=
            widget.update.hasImage ||
        oldWidget.service != widget.service) {
      _loadImage();
    }
  }

  // Load cultivation photograph
  void _loadImage() {
    _imageFuture = widget.update.hasImage
        ? widget.service.viewOrderUpdateImage(
            orderId: widget.orderId,
            updateId: widget.update.id,
          )
        : null;
  }

  // Full-screen image viewer
  void _openImage(Uint8List bytes) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: const Text('Cultivation Photo'),
          ),
          body: Center(
            child: InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Format tag text
  String _formatLabel(String value) {
    final text = value.replaceAll('_', ' ').trim();

    if (text.isEmpty) return text;

    return text[0].toUpperCase() + text.substring(1);
  }

  // Small rounded tags
  Widget _buildTag(
    String label, {
    bool highlighted = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: highlighted
            ? lightGreen
            : const Color(0xFFF2F3F0),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _formatLabel(label),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: highlighted
              ? primaryColor
              : secondaryText,
        ),
      ),
    );
  }

  // Post header
  Widget _buildHeader() {
    final update = widget.update;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        16, 16, 16, 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: lightGreen,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.eco_outlined,
                  color: primaryColor,
                  size: 23,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      update.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: primaryColor,
                        height: 1.3,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      update.displayDate,
                      style: const TextStyle(
                        fontSize: 12,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _buildTag(
                update.formattedGrowthStage,
                highlighted: true,
              ),

              _buildTag(
                update.formattedUpdateType,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Image loading error
  Widget _buildImageError() {
    return ColoredBox(
      color: const Color(0xFFF2F4EF),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.image_not_supported_outlined,
              size: 32,
              color: secondaryText,
            ),

            const SizedBox(height: 8),

            TextButton.icon(
              onPressed: () {
                setState(_loadImage);
              },
              icon: const Icon(
                Icons.refresh,
                size: 18,
              ),
              label: const Text('Retry loading photo'),
              style: TextButton.styleFrom(
                foregroundColor: primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Edge-to-edge cultivation photograph
  Widget _buildImage() {
    if (_imageFuture == null) {
      return const SizedBox.shrink();
    }

    return AspectRatio(
      aspectRatio: 4 / 3,

      child: FutureBuilder<Uint8List>(
        future: _imageFuture,

        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const ColoredBox(
              color: Color(0xFFF2F4EF),
              child: Center(
                child: CircularProgressIndicator(
                  color: primaryColor,
                  strokeWidth: 2,
                ),
              ),
            );
          }

          if (snapshot.hasError ||
              !snapshot.hasData ||
              snapshot.data!.isEmpty) {
            return _buildImageError();
          }

          return GestureDetector(
            onTap: () => _openImage(snapshot.data!),

            child: Image.memory(
              snapshot.data!,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,

              errorBuilder: (_, __, ___) =>
                  _buildImageError(),
            ),
          );
        },
      ),
    );
  }

  // Cultivation progress indicator
  Widget _buildProgress() {
    final progress = widget.update.progressPercentage;

    if (progress == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(
          height: 28,
          thickness: 1,
          color: Color(0xFFEEEEEA),
        ),

        Row(
          children: [
            const Expanded(
              child: Text(
                'Cultivation progress',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: secondaryText,
                ),
              ),
            ),

            Text(
              '$progress%',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: primaryColor,
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: (progress / 100)
                .clamp(0.0, 1.0)
                .toDouble(),
            minHeight: 6,
            color: primaryColor,
            backgroundColor: lightGreen,
          ),
        ),
      ],
    );
  }

  // Description and progress below the photograph
  Widget _buildPostBody() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        16, 14, 16, 18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.update.description,
            style: const TextStyle(
              fontSize: 14,
              height: 1.6,
              color: Color(0xFF343B35),
              fontWeight: FontWeight.w400,
            ),
          ),

          _buildProgress(),
        ],
      ),
    );
  }

  // Complete cultivation post
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,

      margin: const EdgeInsets.only(bottom: 20),

      clipBehavior: Clip.antiAlias,

      decoration: BoxDecoration(
        color: Colors.white,

        borderRadius: BorderRadius.circular(16),

        border: Border.all(
          color: const Color(0xFFE7E9E3),
          width: 0.8,
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),

          if (widget.update.hasImage)
            _buildImage(),

          _buildPostBody(),
        ],
      ),
    );
  }
}

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../services/marketplace_service.dart';


class MarketplaceImage extends StatefulWidget {
  final int? imageId;

  final MarketplaceService service;

  final double height;

  final BoxFit fit;

  const MarketplaceImage({
    super.key,
    required this.imageId,
    required this.service,
    this.height = 180,
    this.fit = BoxFit.cover,
  });

  @override
  State<MarketplaceImage> createState() =>
      _MarketplaceImageState();
}


class _MarketplaceImageState
    extends State<MarketplaceImage> {

  Future<Uint8List>? _imageFuture;

  @override
  void initState() {
    super.initState();

    _loadImage();
  }

  @override
  void didUpdateWidget(
    covariant MarketplaceImage oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);

    if (
      oldWidget.imageId != widget.imageId ||
      oldWidget.service != widget.service
    ) {
      _loadImage();
    }
  }

  void _loadImage() {
    final imageId = widget.imageId;

    _imageFuture = imageId == null
        ? null
        : widget.service.viewImage(
            imageId: imageId,
          );
  }

  Widget _placeholder({
    bool isLoading = false,
  }) {
    return Container(
      height: widget.height,
      width: double.infinity,

      color: const Color(0xFFE3EBDD),

      alignment: Alignment.center,

      child: isLoading
          ? const CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF214D35),
            )
          : const Icon(
              Icons.agriculture_outlined,
              color: Color(0xFF82A375),
              size: 48,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_imageFuture == null) {
      return _placeholder();
    }

    return FutureBuilder<Uint8List>(
      future: _imageFuture,

      builder: (context, snapshot) {

        if (
          snapshot.connectionState ==
          ConnectionState.waiting
        ) {
          return _placeholder(
            isLoading: true,
          );
        }

        if (
          snapshot.hasError ||
          !snapshot.hasData
        ) {
          return _placeholder();
        }

        return Image.memory(
          snapshot.data!,

          height: widget.height,

          width: double.infinity,

          fit: widget.fit,

          cacheWidth: widget.fit == BoxFit.cover
              ? 1000
              : null,

          errorBuilder: (
            context,
            error,
            stackTrace,
          ) {
            return _placeholder();
          },
        );
      },
    );
  }
}
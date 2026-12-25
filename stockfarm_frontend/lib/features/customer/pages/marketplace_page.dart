import 'package:flutter/material.dart';

import 'package:stockfarm/core/network/api_client.dart';
import 'package:stockfarm/core/storage/token_storage.dart';

import '../marketplace/services/marketplace_service.dart';

import '../marketplace/presentation/pages/marketplace_page.dart'
    as marketplace_module;


class MarketplacePage extends StatefulWidget {
  const MarketplacePage({super.key});

  @override
  State<MarketplacePage> createState() =>
      _MarketplacePageState();
}


class _MarketplacePageState
    extends State<MarketplacePage> {

  late final MarketplaceService _marketplaceService;

  @override
  void initState() {
    super.initState();

    _marketplaceService = MarketplaceService(
      ApiClient(),
      TokenStorage(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return marketplace_module.MarketplacePage(
      service: _marketplaceService,
    );
  }
}
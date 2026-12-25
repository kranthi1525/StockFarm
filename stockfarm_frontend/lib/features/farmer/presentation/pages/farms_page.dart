import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';

import '../../farms/services/farm_service.dart';

import '../../farms/presentation/pages/farms_page.dart'
    as farm_module;

class FarmsPage extends StatefulWidget {

  const FarmsPage({super.key});

  @override
  State<FarmsPage> createState() => _FarmsPageState();
}

class _FarmsPageState extends State<FarmsPage> {

  late final FarmService _farmService;

  @override
  void initState() {
    super.initState();

    _farmService = FarmService(
      ApiClient(),
      TokenStorage(),
    );
  }

  @override
  Widget build(BuildContext context) {

    return farm_module.FarmsPage(
      service: _farmService,
    );
  }
}
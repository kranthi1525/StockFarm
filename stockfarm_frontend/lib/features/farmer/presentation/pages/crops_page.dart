import 'package:flutter/material.dart';
import 'package:stockfarm/core/network/api_client.dart';
import 'package:stockfarm/core/storage/token_storage.dart';
import 'package:stockfarm/features/farmer/crops/services/crop_service.dart';

import '../../../../core/network/api_client.dart';

import '../../../../../core/storage/token_storage.dart';

import '../../crops/services/crop_service.dart';

import '../../crops/presentation/pages/crops_page.dart'
    as crop_module;

class CropsPage extends StatefulWidget {

  const CropsPage({
    super.key,
  });

  @override
  State<CropsPage> createState() =>
      _CropsPageState();
}

class _CropsPageState extends State<CropsPage> {

  late final CropService _cropService;

  @override
  void initState() {
    super.initState();

    _cropService = CropService(
      ApiClient(),
      TokenStorage(),
    );
  }

  @override
  Widget build(BuildContext context) {

    return crop_module.CropsPage(
      service: _cropService,
    );
  }
}
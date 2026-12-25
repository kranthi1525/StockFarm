import 'package:flutter/material.dart';

import '../../models/crop_details_model.dart';
import '../../models/cultivation_update_model.dart';
import '../../services/crop_service.dart';

import '../widgets/crop_form_helpers.dart';
import '../widgets/cultivation_update_card.dart';

import 'add_cultivation_update_page.dart';

class CultivationUpdatesPage extends StatefulWidget {
  final int cropId;
  final CropService service;

  const CultivationUpdatesPage({
    super.key,
    required this.cropId,
    required this.service,
  });

  @override
  State<CultivationUpdatesPage> createState() =>
      _CultivationUpdatesPageState();
}

class _CultivationUpdatesPageState
    extends State<CultivationUpdatesPage> {

  CropDetailsModel? _details;
  CultivationTimelineModel? _timeline;

  final List<CultivationUpdateModel> _updates = [];

  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isBusy = false;

  String? _error;

  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    _loadUpdates();
  }

  Future<void> _loadUpdates() async {

    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {

      final details = await widget.service.getcrop(
        cropId: widget.cropId,
      );

      final timeline =
          await widget.service.getCultivationUpdates(
        cropId: widget.cropId,
        page: 1,
      );

      if (!mounted) return;

      setState(() {
        _details = details;
        _timeline = timeline;

        _updates
          ..clear()
          ..addAll(timeline.updates);

        _currentPage = 1;
      });

    } catch (e) {

      if (!mounted) return;

      setState(() {
        _error = e.toString();
      });

    } finally {

      if (mounted) {
        setState(() => _isLoading = false);
      }

    }
  }

  Future<void> _loadMore() async {

    if (_isLoadingMore ||
        _isLoading ||
        _isBusy ||
        _timeline?.hasMore != true) {
      return;
    }

    setState(() => _isLoadingMore = true);

    try {

      final nextPage = _currentPage + 1;

      final timeline =
          await widget.service.getCultivationUpdates(
        cropId: widget.cropId,
        page: nextPage,
      );

      if (!mounted) return;

      setState(() {

        final existingIds =
            _updates.map((update) => update.id).toSet();

        _updates.addAll(
          timeline.updates.where(
            (update) => !existingIds.contains(update.id),
          ),
        );

        _timeline = timeline;
        _currentPage = nextPage;
      });

    } catch (e) {

      if (!mounted) return;

      showCropMessage(
        context,
        e.toString(),
        isError: true,
      );

    } finally {

      if (mounted) {
        setState(() => _isLoadingMore = false);
      }

    }
  }

  Future<void> _addUpdate() async {

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddCultivationUpdatePage(
          cropId: widget.cropId,
          service: widget.service,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _loadUpdates();
    }
  }

  Future<void> _viewImage(int updateId) async {

    if (_isBusy) return;

    setState(() => _isBusy = true);

    try {

      final bytes = await widget.service.viewUpdateImage(
        updateId: updateId,
      );

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return Dialog(
            backgroundColor: Colors.black,

            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [

                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                    },
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                    ),
                  ),
                ),

                Flexible(
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 4,

                    child: Image.memory(
                      bytes,
                      fit: BoxFit.contain,

                      errorBuilder: (
                        context,
                        error,
                        stackTrace,
                      ) {
                        return const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Unable to decode photograph',
                            style: TextStyle(
                              color: Colors.white,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );

    } catch (e) {

      if (!mounted) return;

      showCropMessage(
        context,
        e.toString(),
        isError: true,
      );

    } finally {

      if (mounted) {
        setState(() => _isBusy = false);
      }

    }
  }

  Future<void> _changeStatus(String newStatus) async {

    if (_isBusy) return;

    final isStarting = newStatus == 'cultivating';

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(

          title: Text(
            isStarting
                ? 'Start Cultivation?'
                : 'Mark Harvest Ready?',
          ),

          content: Text(
            isStarting
                ? 'Confirm that cultivation has started.'
                : 'Confirm that the crop is ready for harvesting. '
                  'This will close the listing for new purchases.',
          ),

          actions: [

            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Confirm'),
            ),

          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);

    try {

      await widget.service.updateCultivationStatus(
        cropId: widget.cropId,
        cultivationStatus: newStatus,
      );

      if (!mounted) return;

      showCropMessage(
        context,
        'Cultivation status updated successfully',
      );

      await _loadUpdates();

    } catch (e) {

      if (!mounted) return;

      showCropMessage(
        context,
        e.toString(),
        isError: true,
      );

    } finally {

      if (mounted) {
        setState(() => _isBusy = false);
      }

    }
  }

  Widget _buildSummary() {

    final crop = _details!.crop;
    final progress = _timeline!.latestProgress;

    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: cropPrimaryColor,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          Text(
            crop.displayName,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            crop.farmName,
            style: const TextStyle(
              color: Colors.white70,
            ),
          ),

          const SizedBox(height: 24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [

              const Text(
                'Reported Progress',
                style: TextStyle(color: Colors.white70),
              ),

              Text(
                progress == null ? 'Not reported' : '$progress%',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),

            ],
          ),

          const SizedBox(height: 12),

          if (progress != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress.clamp(0, 100).toDouble() / 100,
                minHeight: 8,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation(
                  Color(0xFFB5D6A2),
                ),
              ),
            ),

          const SizedBox(height: 20),

          Text(
            'Status: ${cropDisplayLabel(
              _timeline!.cultivationStatus,
            )}',
            style: const TextStyle(color: Colors.white),
          ),

          const SizedBox(height: 6),

          Text(
            'Total Updates: ${_timeline!.totalUpdates}',
            style: const TextStyle(color: Colors.white70),
          ),

        ],
      ),
    );
  }

  Widget _buildActions() {

    final crop = _details!.crop;

    final disabled =
        _isBusy || _isLoading || _isLoadingMore;

    final startDate = DateTime.tryParse(
      crop.cultivationStartDate,
    );

    final now = cropNowIST();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final canStart = crop.canStartCultivation &&
        startDate != null &&
        !startDate.isAfter(today);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [

        if (crop.canAddUpdate)
          ElevatedButton.icon(
            onPressed: disabled ? null : _addUpdate,

            icon: const Icon(Icons.add),

            label: const Text('Add Cultivation Update'),

            style: ElevatedButton.styleFrom(
              backgroundColor: cropPrimaryColor,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
            ),
          ),

        if (crop.canStartCultivation) ...[

          const SizedBox(height: 10),

          OutlinedButton.icon(
            onPressed: disabled || !canStart
                ? null
                : () => _changeStatus('cultivating'),

            icon: const Icon(Icons.agriculture_outlined),

            label: const Text('Start Cultivation'),
          ),

          if (!canStart)
            const Text(
              'Cultivation can start on or after '
              'the registered start date.',
              style: TextStyle(fontSize: 12),
            ),

        ],

        if (crop.canMarkHarvestReady) ...[

          const SizedBox(height: 10),

          OutlinedButton.icon(
            onPressed: disabled
                ? null
                : () => _changeStatus('harvest_ready'),

            icon: const Icon(Icons.grass),

            label: const Text('Mark Harvest Ready'),
          ),

        ],

      ],
    );
  }

  Widget _buildBody() {

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [

              const Icon(
                Icons.error_outline,
                size: 48,
              ),

              const SizedBox(height: 12),

              Text(
                _error!,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16),

              ElevatedButton(
                onPressed: _loadUpdates,
                child: const Text('Retry'),
              ),

            ],
          ),
        ),
      );
    }

    if (_details == null || _timeline == null) {
      return const Center(
        child: Text('No cultivation information available'),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        if (!_isBusy && !_isLoadingMore) {
          await _loadUpdates();
        }
      },

      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),

        children: [

          _buildSummary(),

          const SizedBox(height: 18),

          _buildActions(),

          const SizedBox(height: 24),

          const Text(
            'Cultivation Timeline',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: cropPrimaryColor,
            ),
          ),

          const SizedBox(height: 16),

          if (_updates.isEmpty)

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),

              child: Column(
                children: [

                  Icon(
                    Icons.timeline,
                    size: 48,
                    color: Colors.grey,
                  ),

                  SizedBox(height: 12),

                  Text('No cultivation updates yet'),

                  SizedBox(height: 6),

                  Text(
                    'Published updates will appear here.',
                    textAlign: TextAlign.center,
                  ),

                ],
              ),
            ),

          ..._updates.map(
            (update) => Padding(
              padding: const EdgeInsets.only(bottom: 12),

              child: CultivationUpdateCard(
                update: update,

                onViewImage: update.hasImage && !_isBusy
                    ? () => _viewImage(update.id)
                    : null,
              ),
            ),
          ),

          if (_timeline!.hasMore)
            OutlinedButton(
              onPressed: _isLoadingMore || _isBusy
                  ? null
                  : _loadMore,

              child: _isLoadingMore
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Load More Updates'),
            ),

        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return PopScope(
      canPop: !_isBusy,

      child: Scaffold(
        backgroundColor: cropBackgroundColor,

        appBar: AppBar(
          title: const Text('Cultivation Updates'),
          backgroundColor: cropBackgroundColor,
          automaticallyImplyLeading: !_isBusy,
        ),

        body: SafeArea(
          child: Column(
            children: [

              if (_isBusy)
                const LinearProgressIndicator(),

              Expanded(
                child: _buildBody(),
              ),

            ],
          ),
        ),
      ),
    );
  }
}
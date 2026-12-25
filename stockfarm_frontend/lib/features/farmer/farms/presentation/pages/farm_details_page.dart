import 'package:flutter/material.dart';

import '../../models/farm_details_model.dart';
import '../../models/farm_document_model.dart';
import '../../services/farm_service.dart';

import '../widgets/farm_status_badge.dart';
import '../steps/farm_documents_step.dart';

import 'farm_registration_page.dart';

class FarmDetailsPage extends StatefulWidget {
  final int farmId;
  final FarmService service;

  const FarmDetailsPage({
    super.key,
    required this.farmId,
    required this.service,
  });

  @override
  State<FarmDetailsPage> createState() =>
      _FarmDetailsPageState();
}

class _FarmDetailsPageState
    extends State<FarmDetailsPage> {

  static const green = Color(0xFF214D35);
  static const cream = Color(0xFFF7F7EE);

  FarmDetailsModel? _details;

  bool _loading = true;
  bool _busy = false;

  String? _error;

  @override
  void initState() {
    super.initState();
    _loadFarm();
  }

  Future<void> _loadFarm() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final details = await widget.service.getFarm(
        farmId: widget.farmId,
      );

      if (!mounted) return;

      setState(() {
        _details = details;
      });

    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
      });

    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _editFarm() async {
    if (_busy || _details?.isEditable != true) {
      return;
    }

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FarmRegistrationPage(
          service: widget.service,
          initialDetails: _details,
        ),
      ),
    );

    if (!mounted) return;

    await _loadFarm();

    if (result == true) {
      _message('Farm submitted for verification');
    }
  }

  Future<void> _viewDocument(
    FarmDocumentModel document,
  ) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await openFarmDocument(
        context: context,
        document: document,
        service: widget.service,
      );
    } catch (error) {
      _message(error.toString());
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _deactivateFarm() async {
    if (_busy || _details?.isEditable != true) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Deactivate Farm?'),
          content: const Text(
            'This farm will become inactive. '
            'Its information will remain available, '
            'but it cannot be edited or submitted.',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pop(context, true),
              child: const Text(
                'Deactivate',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);

    try {
      await widget.service.deactivatefarm(
        farmId: widget.farmId,
      );

      await _loadFarm();

      _message('Farm deactivated successfully');

    } catch (error) {
      _message(error.toString());

    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(
    String title,
    List<Widget> children,
  ) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: green,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _notice(
    String message,
    Color color,
  ) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: TextStyle(color: color),
      ),
    );
  }

  Widget _content() {
    final details = _details!;
    final farm = details.farm;

    return RefreshIndicator(
      onRefresh: _loadFarm,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: green,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.grass_rounded,
                  color: Colors.white,
                  size: 42,
                ),

                const SizedBox(height: 12),

                Text(
                  farm.farmName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  farm.location,
                  style: const TextStyle(
                    color: Colors.white70,
                  ),
                ),

                const SizedBox(height: 14),

                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.circular(20),
                  ),
                  child: FarmStatusBadge(
                    status: farm.verificationStatus,
                    isActive: farm.isActive,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          if (_busy)
            const LinearProgressIndicator(),

          if (!farm.isActive)
            _notice(
              'This farm is inactive.',
              Colors.blueGrey,
            )
          else if (farm.isPending)
            _notice(
              'Your farm is under verification. '
              'Editing is currently disabled.',
              Colors.orange.shade900,
            )
          else if (farm.isRejected)
            _notice(
              'Review Remarks:\n'
              '${farm.reviewRemarks ?? 'Farm rejected'}',
              Colors.red.shade700,
            )
          else if (farm.isApproved)
            _notice(
              'Farm approved. You can register crops '
              'on this farm.',
              green,
            ),

          _section(
            'Farm Information',
            [
              _row('Farm Name', farm.farmName),
              _row(
                'Description',
                farm.description ?? 'Not provided',
              ),
              _row('Land Area', farm.fromattedArea),
              _row('Ownership', farm.ownershipType),
              _row(
                'Soil Type',
                farm.soilType ?? 'Not provided',
              ),
              _row(
                'Irrigation',
                farm.irrigationType ?? 'Not provided',
              ),
            ],
          ),

          _section(
            'Location',
            [
              _row('Village', farm.village),
              _row('District', farm.district),
              _row('State', farm.state),
              _row('PIN Code', farm.pincode),
              _row(
                'Latitude',
                farm.latitude?.toString() ??
                    'Not provided',
              ),
              _row(
                'Longitude',
                farm.longitude?.toString() ??
                    'Not provided',
              ),
            ],
          ),

          _section(
            'Farm Documents',
            [
              if (details.documents.isEmpty)
                const Text('No documents uploaded'),

              ...details.documents.map((document) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.description_outlined,
                    color: green,
                  ),
                  title: Text(
                    document.documentTitle,
                  ),
                  subtitle: Text(
                    '${document.originalName}\n'
                    '${document.formattedSize}',
                  ),
                  trailing: IconButton(
                    onPressed: _busy
                        ? null
                        : () => _viewDocument(document),
                    icon: const Icon(
                      Icons.visibility_outlined,
                    ),
                  ),
                );
              }),
            ],
          ),

          _section(
            'Verification Information',
            [
              _row(
                'Status',
                farm.verificationStatus,
              ),
              _row(
                'Submitted At',
                farm.submittedAt ?? 'Not submitted',
              ),
              _row(
                'Reviewed At',
                farm.reviewedAt ?? 'Not reviewed',
              ),
            ],
          ),

          if (details.isEditable) ...[
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _busy ? null : _editFarm,
                icon: const Icon(Icons.edit_outlined),
                label: Text(
                  farm.isRejected
                      ? 'Edit & Resubmit'
                      : 'Continue Registration',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: green,
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed:
                  _busy ? null : _deactivateFarm,
              icon: const Icon(Icons.block),
              label: const Text('Deactivate Farm'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: cream,
        appBar: AppBar(
          title: const Text('Farm Details'),
          backgroundColor: cream,
          actions: [
            IconButton(
              onPressed:
                  _busy || _loading ? null : _loadFarm,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: _loadFarm,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _content(),
      ),
    );
  }
}
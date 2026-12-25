
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../models/harvest_model.dart';
import '../../services/harvest_service.dart';

import 'submit_harvest_page.dart';

class HarvestPage extends StatefulWidget {
  final int cropId;
  final HarvestService service;

  const HarvestPage({
    super.key,
    required this.cropId,
    required this.service,
  });

  @override
  State<HarvestPage> createState() =>
      _HarvestPageState();
}

class _HarvestPageState extends State<HarvestPage> {

  static const green = Color(0xFF214D35);
  static const cream = Color(0xFFF7F7EE);

  HarvestModel? _harvest;

  bool _isLoading = true;
  bool _isUploading = false;

  String? _error;

  @override
  void initState() {
    super.initState();

    _loadHarvest();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ==========================================
  // LOAD HARVEST
  // ==========================================

  Future<void> _loadHarvest() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await widget.service.getHarvest(
        cropId: widget.cropId,
      );

      if (!mounted) return;

      setState(() {
        _harvest = result;
      });

    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
      });

    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ==========================================
  // OPEN SUBMISSION PAGE
  // ==========================================

  Future<void> _openSubmitPage() async {
    if (_harvest == null || !_harvest!.canSubmit) {
      return;
    }

    await Navigator.push(
      context,

      MaterialPageRoute(
        builder: (_) => SubmitHarvestPage(
          harvest: _harvest!,
          service: widget.service,
        ),
      ),
    );

    if (!mounted) return;

    await _loadHarvest();
  }

  // ==========================================
  // ADD EVIDENCE
  // ==========================================

  Future<void> _uploadEvidence() async {
    if (
      _isUploading ||
      _harvest == null ||
      !_harvest!.canUploadEvidence
    ) {
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,

        allowedExtensions: [
          'jpg',
          'jpeg',
          'png',
        ],
      );

      if (
        files == null ||
        files.isEmpty ||
        !mounted
      ) {
        return;
      }

     final file = files.first;

      if (file.path == null) {
        _showMessage('Unable to access image.');
        return;
      }

      final fileSize = await File(file.path!).length();

      if (!mounted) return;

      if (fileSize > 5 * 1024 * 1024) {
        _showMessage('Image must not exceed 5 MB.');
        return;
      }

      final message = await widget.service.uploadEvidence(
        reportId: _harvest!.report!.id,

        filePath: file.path!,
        fileName: file.name,
      );

      if (!mounted) return;

      _showMessage(message);

      await _loadHarvest();

    } catch (e) {
      _showMessage(e.toString());

    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  // ==========================================
  // VIEW EVIDENCE
  // ==========================================

  void _viewEvidence(
    HarvestEvidenceModel evidence,
  ) {
    final imageFuture = widget.service.viewEvidence(
      evidenceId: evidence.id,
    );

    Navigator.push(
      context,

      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,

          appBar: AppBar(
            title: Text(evidence.originalName),
          ),

          body: FutureBuilder<Uint8List>(
            future: imageFuture,

            builder: (context, snapshot) {

              if (
                snapshot.connectionState ==
                    ConnectionState.waiting
              ) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (
                snapshot.hasError ||
                !snapshot.hasData
              ) {
                return const Center(
                  child: Text(
                    'Unable to load evidence image',

                    style: TextStyle(
                      color: Colors.white,
                    ),
                  ),
                );
              }

              return Center(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,

                  child: Image.memory(
                    snapshot.data!,

                    fit: BoxFit.contain,

                    errorBuilder: (_, error, stack) {
                      return const Text(
                        'Invalid image response',

                        style: TextStyle(
                          color: Colors.white,
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // ==========================================
  // UI HELPERS
  // ==========================================

  Widget _card(List<Widget> children) {
    return Container(
      width: double.infinity,

      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: children,
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: Text(
        title,

        style: const TextStyle(
          color: green,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _detail(
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 7,
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Expanded(
            child: Text(
              label,

              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
          ),

          const SizedBox(width: 10),

          Flexible(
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

  String _kg(double? value) {
    return value == null
        ? 'Not verified'
        : '${value.toStringAsFixed(3)} kg';
  }

  // ==========================================
  // CROP SUMMARY
  // ==========================================

  Widget _cropSummary(HarvestModel harvest) {
    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: green,
        borderRadius: BorderRadius.circular(18),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Text(
            harvest.cropName,

            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),

          Text(
            harvest.farmName,

            style: const TextStyle(
              color: Colors.white70,
            ),
          ),

          const Divider(color: Colors.white24),

          const Text(
            'Expected Harvest',

            style: TextStyle(
              color: Colors.white70,
            ),
          ),

          Text(
            _kg(harvest.expectedYieldKg),

            style: const TextStyle(
              color: Colors.white,
              fontSize: 27,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            'Shares sold: ${harvest.soldShares}'
            ' / ${harvest.totalShares}',

            style: const TextStyle(
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // VERIFICATION STATUS
  // ==========================================

  Widget _statusCard(
    HarvestReportModel? report,
  ) {
    Color color;
    IconData icon;
    String title;
    String description;

    if (report == null) {
      color = Colors.blueGrey;
      icon = Icons.agriculture;
      title = 'No Harvest Report';
      description =
          'Submit your harvested quantity '
          'when harvesting is completed.';

    } else if (report.isApproved) {
      color = green;
      icon = Icons.verified;
      title = 'Harvest Verified';
      description =
          'Actual harvest quantities have '
          'been allocated to customers.';

    } else if (report.isRejected) {
      color = Colors.red;
      icon = Icons.cancel_outlined;
      title = 'Harvest Report Rejected';
      description =
          'Review the rejection remarks '
          'and submit a new report.';

    } else {
      color = Colors.orange.shade800;
      icon = Icons.hourglass_top;
      title = 'Pending Verification';
      description =
          'Your report is awaiting '
          'independent verification.';
    }

    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withOpacity(0.3),
        ),
      ),

      child: Row(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Icon(icon, color: color, size: 30),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  title,

                  style: TextStyle(
                    color: color,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(description),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // REPORT DETAILS
  // ==========================================

  Widget _reportDetails(
    HarvestReportModel report,
  ) {
    return _card([
      _sectionTitle('Harvest Report'),

      _detail(
        'Reported Yield',
        _kg(report.reportedYieldKg),
      ),

      _detail(
        'Harvest Date',
        report.harvestDate,
      ),

      _detail(
        'Verified Yield',
        _kg(report.verifiedYieldKg),
      ),

      if (report.verifiedHarvestDate != null)
        _detail(
          'Verified Harvest Date',
          report.verifiedHarvestDate!,
        ),

      _detail(
        'Submitted At',
        report.submittedAt,
      ),

      const Divider(),

      const Text(
        'Description',

        style: TextStyle(
          fontWeight: FontWeight.bold,
        ),
      ),

      const SizedBox(height: 8),

      Text(report.description),

      if (
        report.reviewRemarks != null &&
        report.reviewRemarks!.isNotEmpty
      ) ...[
        const Divider(),

        const Text(
          'Verification Remarks',

          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 8),

        Text(report.reviewRemarks!),
      ],
    ]);
  }

  // ==========================================
  // HARVEST DISTRIBUTION
  // ==========================================

  Widget _allocationCard(HarvestModel harvest) {
    return _card([
      _sectionTitle('Harvest Distribution'),

      _detail(
        'Verified Harvest',
        _kg(harvest.actualYieldKg),
      ),

      _detail(
        'Quantity Per Share',
        _kg(harvest.actualQuantityPerShare),
      ),

      _detail(
        'Sold Shares',
        '${harvest.soldShares}',
      ),

      _detail(
        'Unsold Shares',
        '${harvest.totalShares - harvest.soldShares}',
      ),

      const Divider(),

      _detail(
        'Customer Allocation (approx.)',
        _kg(harvest.estimatedCustomerAllocation),
      ),

      _detail(
        'Farmer Retains (approx.)',
        _kg(harvest.estimatedFarmerAllocation),
      ),

      const SizedBox(height: 10),

      const Text(
        'Exact customer quantities are recorded '
        'in individual orders. Small rounding '
        'differences may apply.',

        style: TextStyle(
          color: Colors.black54,
          fontSize: 12,
        ),
      ),
    ]);
  }

  // ==========================================
  // EVIDENCE SECTION
  // ==========================================

  Widget _evidenceCard(HarvestModel harvest) {
    return _card([
      _sectionTitle(
        'Harvest Evidence (${harvest.evidence.length}/3)',
      ),

      ...harvest.evidence.map(
        (evidence) => ListTile(
          contentPadding: EdgeInsets.zero,

          leading: const Icon(
            Icons.image_outlined,
            color: green,
          ),

          title: Text(
            evidence.originalName,

            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          subtitle: Text(
            '${(evidence.fileSize / 1024).toStringAsFixed(0)} KB',
          ),

          trailing: const Icon(
            Icons.visibility_outlined,
          ),

          onTap: () => _viewEvidence(evidence),
        ),
      ),

      if (harvest.canUploadEvidence)
        SizedBox(
          width: double.infinity,

          child: OutlinedButton.icon(
            onPressed: _isUploading
                ? null
                : _uploadEvidence,

            icon: _isUploading
                ? const SizedBox(
                    width: 18,
                    height: 18,

                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.add_a_photo),

            label: Text(
              _isUploading
                  ? 'Uploading...'
                  : 'Add Evidence',
            ),
          ),
        ),
    ]);
  }

  // ==========================================
  // MAIN CONTENT
  // ==========================================

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: green,
        ),
      );
    }

    if (_error != null || _harvest == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              const Icon(
                Icons.error_outline,
                size: 45,
              ),

              const SizedBox(height: 12),

              Text(
                _error ?? 'Harvest unavailable',

                textAlign: TextAlign.center,
              ),

              TextButton(
                onPressed: _loadHarvest,

                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final harvest = _harvest!;

    final report = harvest.report;

    return RefreshIndicator(
      onRefresh: () async {
        if (!_isUploading) {
          await _loadHarvest();
        }
      },

      child: ListView(
        physics:
            const AlwaysScrollableScrollPhysics(),

        padding: const EdgeInsets.all(18),

        children: [
          _cropSummary(harvest),

          const SizedBox(height: 18),

          _statusCard(report),

          if (report != null) ...[
            const SizedBox(height: 18),

            _reportDetails(report),

            const SizedBox(height: 18),

            _evidenceCard(harvest),
          ],

          if (
            report?.isApproved == true &&
            harvest.actualYieldKg != null
          ) ...[
            const SizedBox(height: 18),

            _allocationCard(harvest),
          ],

          if (harvest.canSubmit) ...[
            const SizedBox(height: 24),

            SizedBox(
              height: 52,

              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: green,
                ),

                onPressed: _openSubmitPage,

                icon: const Icon(Icons.agriculture),

                label: Text(
                  report?.isRejected == true
                      ? 'Resubmit Harvest Report'
                      : 'Submit Harvest Report',
                ),
              ),
            ),
          ],

          if (
            report == null &&
            !harvest.canSubmit
          ) ...[
            const SizedBox(height: 20),

            const Text(
              'Harvest submission requires an approved, '
              'closed listing and harvest-ready cultivation status.',

              style: TextStyle(
                color: Colors.black54,
              ),
            ),
          ],

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isUploading,

      child: Scaffold(
        backgroundColor: cream,

        appBar: AppBar(
          title: const Text('Harvest Management'),

          backgroundColor: cream,

          actions: [
            IconButton(
              onPressed: _isLoading || _isUploading
                  ? null
                  : _loadHarvest,

              icon: const Icon(Icons.refresh),
            ),
          ],
        ),

        body: _buildContent(),
      ),
    );
  }
}

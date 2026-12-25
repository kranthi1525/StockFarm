import 'package:flutter/material.dart';

import '../models/verification_status_model.dart';
import '../services/verification_service.dart';
import 'verification_form_page.dart';

class VerificationPage extends StatefulWidget {
  final VerificationService verificationService;

  const VerificationPage({
    super.key,
    required this.verificationService,
  });

  @override
  State<VerificationPage> createState() =>
      _VerificationPageState();
}

class _VerificationPageState
    extends State<VerificationPage> {

  VerificationStatusModel? _verification;

  bool _isLoading = true;

  String? _errorMessage;

  static const green = Color(0xFF214D35);

  @override
  void initState() {
    super.initState();
    _loadApplication();
  }

  Future<void> _loadApplication() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await widget.verificationService
          .getApplication();

      if (!mounted) return;

      setState(() {
        _verification = result;
      });

    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
      });

    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openApplication() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      var result = await widget.verificationService
          .getApplication();

      if (!mounted) return;

      if (result.verificationStatus == 'verified' ||
          result.verificationStatus == 'pending') {
        setState(() {
          _verification = result;
        });
        return;
      }

      if (result.application == null ||
          result.application!.status == 'rejected') {

        await widget.verificationService
            .createApplication();

        result = await widget.verificationService
            .getApplication();
      }

      if (!mounted) return;

      final application = result.application;

      if (application == null ||
          application.status != 'draft') {
        throw Exception(
          'No editable application available.',
        );
      }

      setState(() {
        _verification = result;
        _isLoading = false;
      });

      final submitted = await Navigator.push<bool>(
        context,

        MaterialPageRoute(
          builder: (context) => VerificationFormPage(
            application: application,

            verificationService:
                widget.verificationService,
          ),
        ),
      );

      if (!mounted) return;

      await _loadApplication();

      if (!mounted) return;

      if (submitted == true) {

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Verification application submitted successfully!',
            ),

            backgroundColor: Color(0xFF214D35),
          ),
        );
      }

    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
      });

    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildStatusCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        color: const Color(0xFFE3EDDF),
        borderRadius: BorderRadius.circular(22),
      ),

      child: Column(
        children: [
          Icon(
            icon,
            size: 65,
            color: green,
          ),

          const SizedBox(height: 16),

          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: green,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            description,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),

          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage!),

              const SizedBox(height: 16),

              ElevatedButton(
                onPressed: _loadApplication,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final verification = _verification;

    if (verification == null) {
      return const Center(
        child: Text('No verification data available'),
      );
    }

    final status = verification.verificationStatus;
    final application = verification.application;

    final hasDraft = application?.status == 'draft';

    final steps = [
      'Personal information',
      'Farming information',
      'Land information',
      'Supporting documents',
      'Review & submit',
    ];

    return ListView(
      padding: const EdgeInsets.all(20),

      children: [
        if (status == 'verified')
          _buildStatusCard(
            icon: Icons.verified_user,
            title: 'Verified Farmer',
            description:
                'Your farmer verification is approved.',
          )

        else if (status == 'pending')
          _buildStatusCard(
            icon: Icons.access_time,
            title: 'Application Under Review',
            description:
                'Your application is awaiting approval.',
          )

        else if (status == 'rejected')
          _buildStatusCard(
            icon: Icons.info_outline,
            title: hasDraft
                ? 'Continue Your New Application'
                : 'Application Rejected',
            description:
                'You can complete a new application.',
          )

        else
          _buildStatusCard(
            icon: Icons.shield_outlined,
            title: hasDraft
                ? 'Continue Verification'
                : 'Become a Verified Farmer',
            description: hasDraft
                ? 'Resume your saved application.'
                : 'Verify your identity and farming '
                  'details to get started.',
          ),

        const SizedBox(height: 24),

        if (status == 'unverified' ||
            status == 'rejected') ...[
          const Text(
            'Verification Steps',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 10),

          ...List.generate(
            steps.length,
            (index) => ListTile(
              contentPadding: EdgeInsets.zero,

              leading: CircleAvatar(
                backgroundColor:
                    const Color(0xFFE3EDDF),
                foregroundColor: green,
                child: Text('${index + 1}'),
              ),

              title: Text(steps[index]),
            ),
          ),

          const SizedBox(height: 20),

          SizedBox(
            height: 52,

            child: ElevatedButton(
              onPressed: _openApplication,

              style: ElevatedButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.white,
              ),

              child: Text(
                hasDraft
                    ? 'Resume Application'
                    : status == 'rejected'
                        ? 'Reapply for Verification'
                        : 'Start Verification',
              ),
            ),
          ),
        ],

        const SizedBox(height: 16),

        OutlinedButton.icon(
          onPressed: _loadApplication,
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh Status'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7EE),

      appBar: AppBar(
        title: const Text('Farmer Verification'),
        backgroundColor: const Color(0xFFF7F7EE),
      ),

      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }
}
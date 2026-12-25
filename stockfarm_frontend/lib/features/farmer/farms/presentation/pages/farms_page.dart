import 'package:flutter/material.dart';

import '../../models/farm_model.dart';
import '../../services/farm_service.dart';

import '../widgets/farm_card.dart';

import 'farm_details_page.dart';
import 'farm_registration_page.dart';

class FarmsPage extends StatefulWidget {

  final FarmService service;

  const FarmsPage({
    super.key,
    required this.service,
  });

  @override
  State<FarmsPage> createState() => _FarmsPageState();
}

class _FarmsPageState extends State<FarmsPage> {

  static const green = Color(0xFF214D35);
  static const cream = Color(0xFFF7F7EE);

  List<FarmModel> _farms = [];

  bool _loading = true;

  String? _error;

  @override
  void initState(){
    super.initState();
    refresh();
  }

  Future<void> refresh() async{

    setState(() {
      _loading = true;
      _error = null;
    });

    try {

      final farms = await widget.service.getFarms();

      if(!mounted) return;

      setState(() {
        
        _farms = farms;

      });
    } catch (error){
      
      if(!mounted) return;

      setState(() {
        _error = error.toString();
      });
    } finally{

      if(mounted){
        setState(() {
          _loading = false;
        });
      }
    }
  }
  Future<void> _registerFarm() async {

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FarmRegistrationPage(
          service: widget.service,
        ),
      ),
    );

    if(!mounted) return;

    await refresh();

    if(result == true && mounted){

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Farm submitted for verification',)),
      );
    }
  }

  Future<void> _openFarm(FarmModel farm) async {

    await Navigator.push<void>(
      context, 
      MaterialPageRoute(
        builder: (_) => FarmDetailsPage(
          farmId: farm.id,
          service: widget.service,
        ),
      ),
    );

    if(!mounted) return;
    
    await refresh();

  }

  Widget _statistic(
    String label,
    int count,
  ) {

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            count.toString(),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 5,),

          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),


        ],
      ),
    );
  }

  Widget _overview() {
    final activeFarms = _farms.where(
      (farm) => farm.isActive,
    ).toList();

    final approved = activeFarms.where(
      (farm) => farm.isApproved,
    ).length;

    final pending = activeFarms.where(
      (farm) => farm.isPending,
    ).length;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: green,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'FARM OVERVIEW',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              letterSpacing: 1.2,
            ),
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              _statistic(
                'Active Farms',
                activeFarms.length,
              ),
              _statistic('Approved', approved),
              _statistic('Pending', pending),
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyState(){
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(
            Icons.grass_rounded,
            size: 80,
            color: green.withValues(alpha: 0.5),
          ),

          const SizedBox(height: 20,),

          const Text(
            'No Farms Registred',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: green,
            ),
          ),

          const SizedBox(height: 8,),

          const Text(
            'Register your first agricultural farm '
            'to start listing crops on StockFarm.',
            textAlign: TextAlign.center,
          )
        ],
      ),
    );
  }

  Widget _errorState(){

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            const Icon(
              Icons.info_outline,
              size: 50,
              color: green,
            ),

            const SizedBox(height: 16,),

            Text(
              _error ?? 'Unable to load farms',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 16,),

            ElevatedButton.icon(
              onPressed: refresh,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
   @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: green,
                ),
              )
            : _error != null
                ? _errorState()
                : RefreshIndicator(
                    onRefresh: refresh,
                    child: ListView(
                      physics:
                          const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'My Farms',
                                    style: TextStyle(
                                      color: green,
                                      fontSize: 28,
                                      fontWeight:
                                          FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 5),
                                  Text(
                                    'Manage your agricultural '
                                    'properties',
                                  ),
                                ],
                              ),
                            ),

                            IconButton(
                              onPressed: refresh,
                              icon: const Icon(
                                Icons.refresh,
                                color: green,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 22),

                        _overview(),

                        const SizedBox(height: 18),

                        SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: _registerFarm,
                            icon: const Icon(Icons.add),
                            label: const Text(
                              'Register New Farm',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: green,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        Text(
                          'Registered Farms (${_farms.length})',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: green,
                          ),
                        ),

                        const SizedBox(height: 16),

                        if (_farms.isEmpty)
                          _emptyState(),

                        ..._farms.map((farm) {
                          return FarmCard(
                            farm: farm,
                            onTap: () => _openFarm(farm),
                          );
                        }),
                      ],
                    ),
                  ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../models/order_history_model.dart';
import '../../services/order_service.dart';

import '../widgets/customer_order_card.dart';

import 'checkout_page.dart';
import 'order_details_page.dart';

class CustomerOrdersPage extends StatefulWidget {
  final OrderService service;

  const CustomerOrdersPage({
    super.key,
    required this.service,
  });

  @override
  State<CustomerOrdersPage> createState() =>
      _CustomerOrdersPageState();
}

class _CustomerOrdersPageState
    extends State<CustomerOrdersPage> {

  static const primaryColor = Color(0xFF214D35);
  static const backgroundColor = Color(0xFFF7F7EE);

  final List<OrderHistoryItem> _orders = [];

  final Map<String, String> _filters = {
    'all': 'All Orders',
    'active': 'Active',
    'pending': 'Pending',
    'completed': 'Completed',
    'cancelled': 'Closed',
  };

  String _selectedFilter = 'all';

  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;

  int _currentPage = 1;
  int _totalRecords = 0;

  int _requestVersion = 0;

  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final requestVersion = ++_requestVersion;

    setState(() {
      _isLoading = true;
      _isLoadingMore = false;
      _error = null;
      _orders.clear();
      _currentPage = 1;
      _totalRecords = 0;
      _hasMore = false;
    });

    try {
      final result = await widget.service.getOrders(
        filter: _selectedFilter,
        page: 1,
      );

      if (!mounted ||
          requestVersion != _requestVersion) {
        return;
      }

      setState(() {
        _orders.addAll(result.orders);
        _currentPage = result.currentPage;
        _totalRecords = result.totalRecords;
        _hasMore = result.hasMore;
      });
    } catch (e) {
      if (!mounted ||
          requestVersion != _requestVersion) {
        return;
      }

      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted &&
          requestVersion == _requestVersion) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading ||
        _isLoadingMore ||
        !_hasMore) {
      return;
    }

    final requestVersion = _requestVersion;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      final result = await widget.service.getOrders(
        filter: _selectedFilter,
        page: _currentPage + 1,
      );

      if (!mounted ||
          requestVersion != _requestVersion) {
        return;
      }

      final existingIds =
          _orders.map((item) => item.order.id).toSet();

      setState(() {
        _orders.addAll(
          result.orders.where(
            (item) => !existingIds.contains(item.order.id),
          ),
        );

        _currentPage = result.currentPage;
        _totalRecords = result.totalRecords;
        _hasMore = result.hasMore;
      });
    } catch (e) {
      if (!mounted ||
          requestVersion != _requestVersion) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load more orders'),
        ),
      );
    } finally {
      if (mounted &&
          requestVersion == _requestVersion) {
        setState(() {
          _isLoadingMore = false;
        });
      }
    }
  }

  void _changeFilter(String filter) {
    if (_selectedFilter == filter) return;

    setState(() {
      _selectedFilter = filter;
    });

    _loadOrders();
  }

  Future<void> _openOrder(
    OrderHistoryItem item,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => item.order.isPendingPayment
            ? CheckoutPage(
                order: item.order,
                service: widget.service,
              )
            : OrderDetailsPage(
                order: item.order,
                service: widget.service,
              ),
      ),
    );

    if (mounted) {
      await _loadOrders();
    }
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        20, 20, 16, 12,
      ),

      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                Text(
                  'My Orders',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),

                SizedBox(height: 5),

                Text(
                  'Manage and track your harvest shares',
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            onPressed: _isLoading
                ? null
                : _loadOrders,
            icon: const Icon(
              Icons.refresh,
              color: primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 52,

      child: ListView(
        scrollDirection: Axis.horizontal,

        padding: const EdgeInsets.symmetric(
          horizontal: 16,
        ),

        children: _filters.entries.map((entry) {
          final selected =
              _selectedFilter == entry.key;

          return Padding(
            padding: const EdgeInsets.only(right: 8),

            child: ChoiceChip(
              label: Text(entry.value),

              selected: selected,

              showCheckmark: false,

              selectedColor: primaryColor,

              backgroundColor: Colors.white,

              labelStyle: TextStyle(
                color: selected
                    ? Colors.white
                    : primaryColor,
                fontWeight: FontWeight.w500,
              ),

              onSelected: (_) {
                _changeFilter(entry.key);
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),

      children: [
        const SizedBox(height: 90),

        Icon(
          Icons.shopping_bag_outlined,
          size: 72,
          color: Colors.grey.shade400,
        ),

        const SizedBox(height: 20),

        const Center(
          child: Text(
            'No orders found',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        const SizedBox(height: 10),

        Center(
          child: Text(
            _selectedFilter == 'all'
                ? 'Your purchased shares will appear here.'
                : 'No orders in this category.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.black54,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrders() {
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

              const Text('Unable to retrieve orders'),

              TextButton(
                onPressed: _loadOrders,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadOrders,

      child: _orders.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              physics:
                  const AlwaysScrollableScrollPhysics(),

              padding: const EdgeInsets.all(16),

              itemCount:
                  _orders.length + (_hasMore ? 1 : 0),

              itemBuilder: (context, index) {
                if (index == _orders.length) {
                  return Center(
                    child: TextButton(
                      onPressed: _isLoadingMore
                          ? null
                          : _loadMore,

                      child: Text(
                        _isLoadingMore
                            ? 'Loading...'
                            : 'Load More Orders',
                      ),
                    ),
                  );
                }

                final item = _orders[index];

                return CustomerOrderCard(
                  key: ValueKey(item.order.id),
                  item: item,
                  onTap: () => _openOrder(item),
                );
              },
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,

      child: Column(
        children: [
          _buildHeader(),

          _buildFilters(),

          if (!_isLoading && _error == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                20, 8, 20, 0,
              ),

              child: Align(
                alignment: Alignment.centerLeft,

                child: Text(
                  '$_totalRecords orders',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
              ),
            ),

          Expanded(
            child: _buildOrders(),
          ),
        ],
      ),
    );
  }
}
